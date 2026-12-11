import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../local/app_database.dart';
import '../local/notification_dao.dart';
import '../models/app_notification.dart';
import 'auth_controller.dart';
import 'settings_controller.dart';

/// Bildirimler: uygulama içi bildirim merkezi (SQLite), yerel bildirimler
/// (flutter_local_notifications) ve Firebase Cloud Messaging jetonu.
///
/// Gönderim modeli: gönderen cihaz alıcının `users/{uid}/inbox/{id}`
/// koleksiyonuna belge yazar ([sendToUser]). Alıcı cihaz bu koleksiyonu
/// dinler, kaydı SQLite'a ekler ve yerel bildirim gösterir. Blaze planında
/// `functions/` içindeki Cloud Function aynı belge için FCM push gönderir.
///
/// FCM `data` alanı gelen kutusu belgesiyle aynı anahtarları taşımalıdır
/// (`id`, `kind`, `title`, `body`, `itemId`, `relatedItemId`,
/// `conversationId`, `tagId`; isteğe bağlı `route`). Böylece ön planda gelen
/// push, gelen kutusu kaydıyla aynı id'yi taşır ve iki kez gösterilmez.
class NotificationRepository {
  NotificationRepository({
    required FirebaseFirestore firestore,
    required AppDatabase db,
    required AuthController auth,
    required SettingsController settings,
    FlutterLocalNotificationsPlugin? plugin,
  })  : _firestore = firestore,
        _db = db,
        _auth = auth,
        _settings = settings,
        _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FirebaseFirestore _firestore;
  final AppDatabase _db;
  final AuthController _auth;
  final SettingsController _settings;
  final FlutterLocalNotificationsPlugin _plugin;

  late final NotificationDao _dao = NotificationDao(_db);

  late final StreamController<String> _taps =
      StreamController<String>.broadcast(onListen: _flushPendingTaps);

  /// Dinleyici yokken gelen dokunmalar (ör. uygulama bildirimle açıldığında).
  final List<String> _pendingTaps = [];

  bool _initialized = false;
  bool _permissionAsked = false;
  int _generation = 0;
  bool _inboxPrimed = false;
  bool _sessionActive = false;
  String? _fcmToken;

  /// Gelen kutusu anlık görüntüleri sırayla işlenir.
  Future<void> _inboxQueue = Future<void>.value();

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _inboxSub;
  StreamSubscription<RemoteMessage>? _foregroundSub;
  StreamSubscription<RemoteMessage>? _openedSub;
  StreamSubscription<String>? _tokenRefreshSub;

  static const _inboxLimit = 50;
  static const _remoteTimeout = Duration(seconds: 10);

  /// Bildirime dokunulunca açılacak uygulama içi rota (ör. `/chats/abc`).
  Stream<String> get taps => _taps.stream;

  /// Mesaj bildirimleri açık mı (sohbet deposu yeni mesajda buna bakar).
  bool get messageNotificationsEnabled => _settings.notifyMessages;

  bool get _supported => !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.macOS);

  CollectionReference<Map<String, dynamic>> _inbox(String uid) =>
      _firestore.collection('users').doc(uid).collection('inbox');

  // ------------------------------------------------------------ Kurulum

  /// Uygulama açılışında bir kez: yerel bildirim eklentisini hazırlar.
  /// İzin burada istenmez; oturum açılınca [requestPermission] çağrılır.
  Future<void> init() async {
    if (_initialized || !_supported) return;
    const darwin = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: darwin,
        macOS: darwin,
      ),
      onDidReceiveNotificationResponse: (response) => _handlePayload(response.payload),
    );
    _initialized = true;

    // Uygulama bir yerel bildirime dokunularak açıldıysa.
    try {
      final launch = await _plugin.getNotificationAppLaunchDetails();
      if (launch?.didNotificationLaunchApp ?? false) {
        _handlePayload(launch!.notificationResponse?.payload);
      }
    } catch (e) {
      debugPrint('Bildirim açılış bilgisi alınamadı: $e');
    }

    // Uygulama bir push bildirimine dokunularak açıldıysa.
    try {
      final initial = await FirebaseMessaging.instance.getInitialMessage().timeout(const Duration(seconds: 3));
      if (initial != null) emitTap(routeForData(initial.data));
    } catch (e) {
      debugPrint('İlk push mesajı alınamadı: $e');
    }
  }

  /// Bildirim izni ister (iOS). İzin verildiyse `true`.
  Future<bool> requestPermission() async {
    if (!_supported) return false;
    try {
      switch (defaultTargetPlatform) {
        case TargetPlatform.iOS:
          final ios = _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
          return await ios?.requestPermissions(alert: true, badge: true, sound: true) ?? false;
        case TargetPlatform.macOS:
          final mac = _plugin.resolvePlatformSpecificImplementation<MacOSFlutterLocalNotificationsPlugin>();
          return await mac?.requestPermissions(alert: true, badge: true, sound: true) ?? false;
        case TargetPlatform.android:
          final android =
              _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
          return await android?.requestNotificationsPermission() ?? false;
        default:
          return false;
      }
    } catch (e) {
      debugPrint('Bildirim izni istenemedi: $e');
      return false;
    }
  }

  // ------------------------------------------------------------- Oturum

  /// Oturum açılınca: gelen kutusunu dinler, FCM jetonunu kaydeder.
  Future<void> start(String uid) async {
    await _cancelListeners();
    final gen = ++_generation;
    _inboxPrimed = false;
    _sessionActive = true;

    _inboxSub = _inbox(uid)
        .orderBy('createdAt', descending: true)
        .limit(_inboxLimit)
        .snapshots()
        .listen(
            (snap) => _inboxQueue = _inboxQueue
                .then((_) => _onInbox(snap, gen))
                .catchError((Object e) => debugPrint('Gelen kutusu işlenemedi: $e')),
            onError: (Object e) => debugPrint('Gelen kutusu dinlenemedi: $e'));

    try {
      _foregroundSub = FirebaseMessaging.onMessage.listen(_onForegroundPush);
      _openedSub = FirebaseMessaging.onMessageOpenedApp.listen((m) => emitTap(routeForData(m.data)));
    } catch (e) {
      debugPrint('FCM dinleyicileri kurulamadı: $e');
    }

    // İzin ve jeton oturum açılışını bekletmez.
    unawaited(_setupPush(uid, gen));
  }

  /// Oturum kapanınca: dinleyicileri durdurur, ekrandaki bildirimleri
  /// kaldırır ve FCM jetonunu geçersiz kılar (bu cihaza o kullanıcı için
  /// push gelmesin).
  Future<void> stop() async {
    await _cancelListeners();
    if (!_sessionActive) return;
    _sessionActive = false;
    if (_initialized) {
      try {
        await _plugin.cancelAll();
      } catch (_) {}
    }
    if (_fcmToken != null) {
      _fcmToken = null;
      try {
        await FirebaseMessaging.instance.deleteToken().timeout(const Duration(seconds: 5));
      } catch (e) {
        debugPrint('FCM jetonu silinemedi: $e');
      }
    }
  }

  /// Çıkıştan hemen önce, kimlik hâlâ geçerliyken çağrılır
  /// (`AuthController.beforeSignOut`): bu cihazın FCM jetonu kullanıcının
  /// `fcmTokens` listesinden çıkarılır. Böylece [stop]'taki jeton silme
  /// başarısız olsa bile (çevrimdışı) aynı cihazda açılan sonraki hesaba
  /// önceki kullanıcının push bildirimleri gitmez. Çevrimdışıyken yazma
  /// sıraya alınır; en çok [timeout] beklenir.
  Future<void> beforeSignOut({Duration timeout = const Duration(seconds: 3)}) async {
    await _tokenRefreshSub?.cancel();
    _tokenRefreshSub = null;
    final uid = _auth.uid;
    if (uid.isEmpty) return;
    try {
      final token = _fcmToken ??
          (_supported ? await FirebaseMessaging.instance.getToken().timeout(const Duration(seconds: 1)) : null);
      if (token == null) return;
      await _firestore.collection('users').doc(uid).update({
        'fcmTokens': FieldValue.arrayRemove([token]),
      }).timeout(timeout);
    } catch (e) {
      debugPrint('FCM jetonu kullanıcıdan çıkarılamadı: $e');
    }
  }

  Future<void> _cancelListeners() async {
    _generation++;
    _inboxPrimed = false;
    await _inboxSub?.cancel();
    await _foregroundSub?.cancel();
    await _openedSub?.cancel();
    await _tokenRefreshSub?.cancel();
    _inboxSub = null;
    _foregroundSub = null;
    _openedSub = null;
    _tokenRefreshSub = null;
  }

  Future<void> _setupPush(String uid, int gen) async {
    if (!_permissionAsked) {
      _permissionAsked = true;
      await requestPermission();
    }
    if (gen != _generation) return;
    try {
      final messaging = FirebaseMessaging.instance;
      // iOS simülatöründe APNs olmadığı için burada hata alınır; sorun değil.
      final token = await messaging.getToken().timeout(const Duration(seconds: 10));
      if (token == null || gen != _generation) return;
      await _saveToken(uid, token);
      _tokenRefreshSub = messaging.onTokenRefresh.listen((t) {
        if (gen == _generation) unawaited(_saveToken(uid, t));
      });
    } catch (e) {
      debugPrint('FCM jetonu alınamadı (yerel bildirimler çalışmaya devam eder): $e');
    }
  }

  Future<void> _saveToken(String uid, String token) async {
    _fcmToken = token;
    try {
      await _firestore.collection('users').doc(uid).set({
        'fcmTokens': FieldValue.arrayUnion([token]),
      }, SetOptions(merge: true)).timeout(_remoteTimeout);
    } catch (e) {
      debugPrint('FCM jetonu kaydedilemedi: $e');
    }
  }

  Future<void> _onInbox(QuerySnapshot<Map<String, dynamic>> snap, int gen) async {
    if (gen != _generation) return;
    // Önbellekten gelen boş ilk anlık görüntü "geçmiş" sayılmaz.
    if (!_inboxPrimed && snap.metadata.isFromCache && snap.docs.isEmpty) return;
    // İlk anlık görüntü geçmiştir: kayıtlar sessizce eklenir (açılışta
    // onlarca bildirim patlamasın), sonrakiler yerel bildirim olarak gösterilir.
    final initial = !_inboxPrimed;
    _inboxPrimed = true;

    for (final change in snap.docChanges) {
      if (gen != _generation) return;
      if (change.type == DocumentChangeType.removed) continue;
      final data = change.doc.data();
      if (data == null) continue;
      final AppNotification n;
      try {
        final parsed = AppNotification.fromFirestore({...data, 'id': data['id'] ?? change.doc.id});
        n = data['read'] == true ? parsed.copyWith(isRead: true) : parsed;
      } catch (e) {
        debugPrint('Geçersiz bildirim belgesi ${change.doc.id}: $e');
        continue;
      }
      if (change.type == DocumentChangeType.added) {
        final inserted = await addLocal(n, show: !initial);
        if (!inserted && n.isRead) await _dao.markRead(n.id);
      } else if (n.isRead) {
        await _dao.markRead(n.id);
      }
    }
  }

  /// Uygulama ön plandayken gelen push. Gelen kutusu dinleyicisi aynı
  /// kaydı zaten getirdiği için id üzerinden tekilleştirilir; mesaj
  /// bildirimleri sohbet dinleyicisi tarafından üretildiği için atlanır.
  Future<void> _onForegroundPush(RemoteMessage m) async {
    final n = notificationFromData(m.data,
        fallbackTitle: m.notification?.title, fallbackBody: m.notification?.body);
    if (n != null) {
      if (n.kind != NotificationKind.message) await addLocal(n);
      return;
    }
    final title = m.notification?.title;
    if (title == null || !_initialized) return;
    try {
      await _plugin.show(
        id: (m.messageId ?? title).hashCode & 0x7fffffff,
        title: title,
        body: m.notification?.body,
        payload: routeForData(m.data),
        notificationDetails: _details(NotificationKind.system, null),
      );
    } catch (e) {
      debugPrint('Push gösterilemedi: $e');
    }
  }

  // -------------------------------------------------------- Bildirim merkezi

  Stream<List<AppNotification>> watchAll() => _dao.watchAll();

  Stream<int> watchUnreadCount({bool excludeMessages = false}) =>
      _dao.watchUnreadCount(excludeMessages: excludeMessages);

  Future<void> markRead(String id) async {
    final n = await _dao.getById(id);
    final changed = await _dao.markRead(id);
    if (changed && n != null && _isInboxBacked(n)) {
      unawaited(_remote('okundu', () => _inbox(_auth.uid).doc(id).update({'read': true})));
    }
  }

  Future<void> markAllRead() async {
    final unread = (await _dao.all()).where((n) => !n.isRead && _isInboxBacked(n)).toList();
    await _dao.markAllRead();
    final uid = _auth.uid;
    for (final n in unread) {
      unawaited(_remote('okundu', () => _inbox(uid).doc(n.id).update({'read': true})));
    }
  }

  /// Sohbet açılınca o sohbetin mesaj bildirimlerini okundu sayar ve
  /// bildirim çubuğundaki bildirimini kaldırır.
  Future<void> markConversationRead(String conversationId) async {
    await _dao.markConversationRead(conversationId);
    if (_initialized) {
      try {
        await _plugin.cancel(id: _conversationPlatformId(conversationId));
      } catch (_) {}
    }
  }

  Future<void> delete(String id) async {
    final n = await _dao.getById(id);
    await _dao.delete(id);
    if (n != null && _isInboxBacked(n)) {
      unawaited(_remote('silme', () => _inbox(_auth.uid).doc(id).delete()));
    }
  }

  /// Başka bir kullanıcının gelen kutusuna bildirim yazar. Belge id'si
  /// bildirim id'sidir; aynı bildirim tekrar gönderilirse üzerine yazılır.
  /// Çevrimdışıyken yazma sıraya alınır, bu çağrı beklemeden döner.
  Future<void> sendToUser(String uid, AppNotification notification) async {
    if (uid.isEmpty) return;
    final me = _auth.uid;
    final data = {
      ...notification.toFirestore(),
      'senderId': me.isNotEmpty ? me : notification.senderId,
      'read': false,
    };
    await _inbox(uid).doc(notification.id).set(data).timeout(_remoteTimeout, onTimeout: () {
      debugPrint('Bildirim çevrimdışı sıraya alındı: ${notification.id}');
    });
  }

  /// Bildirimi SQLite'a ekler (aynı id varsa yok sayar) ve [show] ise yerel
  /// bildirim gösterir. Yeni eklendiyse `true`.
  ///
  /// Yerel bildirim ayarlara uyar: eşleşmeler `notifyMatches`, mesajlar
  /// `notifyMessages`; QR etiket bildirimleri her zaman gösterilir.
  Future<bool> addLocal(AppNotification notification, {bool show = true}) async {
    final inserted = await _dao.insertIfAbsent(notification);
    if (inserted && show && !notification.isRead && _allowsPopup(notification.kind)) {
      await _show(notification);
    }
    return inserted;
  }

  bool _allowsPopup(NotificationKind kind) => switch (kind) {
        NotificationKind.match => _settings.notifyMatches,
        NotificationKind.message => _settings.notifyMessages,
        NotificationKind.tagScan || NotificationKind.system => true,
      };

  /// Başka bir kullanıcının gönderdiği (gelen kutusunda belgesi olan)
  /// bildirim mi? Yerel üretilen mesaj ve kendi eşleşme bildirimleri değildir.
  bool _isInboxBacked(AppNotification n) =>
      n.kind != NotificationKind.message && n.senderId != null && n.senderId != _auth.uid;

  Future<void> _remote(String label, Future<void> Function() op) async {
    if (_auth.uid.isEmpty) return;
    try {
      await op().timeout(_remoteTimeout);
    } catch (e) {
      debugPrint('Gelen kutusu $label başarısız: $e');
    }
  }

  // ------------------------------------------------------ Yerel bildirim

  Future<void> _show(AppNotification n) async {
    if (!_initialized) return;
    try {
      await _plugin.show(
        id: platformIdFor(n),
        title: n.title,
        body: n.body,
        payload: routeFor(n),
        notificationDetails: _details(n.kind, n.conversationId),
      );
    } catch (e) {
      debugPrint('Yerel bildirim gösterilemedi: $e');
    }
  }

  NotificationDetails _details(NotificationKind kind, String? conversationId) {
    final isMessage = kind == NotificationKind.message;
    return NotificationDetails(
      android: AndroidNotificationDetails(
        isMessage ? 'messages' : 'alerts',
        isMessage ? 'Mesajlar' : 'Eşleşmeler ve QR etiketler',
        channelDescription: isMessage
            ? 'Sohbetlerdeki yeni mesajlar'
            : 'Benzer ilan bulunduğunda ve QR etiketiniz okutulduğunda',
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(threadIdentifier: isMessage ? 'chat_$conversationId' : kind.value),
      macOS: DarwinNotificationDetails(threadIdentifier: isMessage ? 'chat_$conversationId' : kind.value),
    );
  }

  /// Platform bildirim id'si. Aynı sohbetin mesajları tek bildirimde
  /// güncellenir; diğerleri bildirim id'sinden türetilir.
  static int platformIdFor(AppNotification n) =>
      n.kind == NotificationKind.message && n.conversationId != null
          ? _conversationPlatformId(n.conversationId!)
          : n.id.hashCode & 0x7fffffff;

  static int _conversationPlatformId(String conversationId) => 'chat_$conversationId'.hashCode & 0x7fffffff;

  // -------------------------------------------------------------- Rotalar

  /// Bildirimin açacağı rota.
  static String routeFor(AppNotification n) {
    switch (n.kind) {
      case NotificationKind.message:
        return n.conversationId != null ? '/chats/${n.conversationId}' : '/chats';
      case NotificationKind.match:
        // Eşleşme ekranı iki ilanı yan yana gösterir; kendi ilanı bilinmiyorsa
        // yalnızca benzer ilan açılır.
        if (n.relatedItemId == null) return '/notifications';
        if (n.itemId == null) return '/items/${n.relatedItemId}';
        return Uri(path: '/match', queryParameters: {'mine': n.itemId, 'theirs': n.relatedItemId}).toString();
      case NotificationKind.tagScan:
        return n.conversationId != null ? '/chats/${n.conversationId}' : '/tags';
      case NotificationKind.system:
        return '/notifications';
    }
  }

  /// Push `data` alanından bildirim kaydı üretir (`id` ve `kind` yoksa `null`).
  /// Id, `id` yoksa Cloud Function'ın eski sürümlerinin gönderdiği
  /// `notificationId` anahtarından okunur.
  static AppNotification? notificationFromData(Map<String, dynamic> data,
      {String? fallbackTitle, String? fallbackBody}) {
    final raw = data['id'];
    final id = raw is String && raw.isNotEmpty ? raw : data['notificationId'];
    final kind = data['kind'];
    if (id is! String || id.isEmpty || kind is! String) return null;
    String? str(String key) {
      final v = data[key];
      return v is String && v.isNotEmpty ? v : null;
    }

    return AppNotification(
      id: id,
      kind: NotificationKind.fromValue(kind),
      title: str('title') ?? fallbackTitle ?? 'Bul-Getir',
      body: str('body') ?? fallbackBody ?? '',
      createdAt: DateTime.now(),
      itemId: str('itemId'),
      relatedItemId: str('relatedItemId'),
      conversationId: str('conversationId'),
      tagId: str('tagId'),
      senderId: str('senderId'),
    );
  }

  /// Push `data` alanındaki rota (`route`) veya bildirim alanlarından türetilen rota.
  static String routeForData(Map<String, dynamic> data) {
    final route = data['route'];
    if (route is String && route.startsWith('/')) return route;
    final n = notificationFromData(data);
    return n != null ? routeFor(n) : '/notifications';
  }

  // ----------------------------------------------------------- Dokunmalar

  void _handlePayload(String? payload) {
    if (payload != null && payload.startsWith('/')) emitTap(payload);
  }

  void emitTap(String route) {
    if (_taps.hasListener) {
      _taps.add(route);
    } else {
      // Uygulama bildirimle açılırken yönlendirici henüz dinlemiyor olabilir.
      _pendingTaps
        ..clear()
        ..add(route);
    }
  }

  void _flushPendingTaps() {
    if (_pendingTaps.isEmpty) return;
    // Yönlendiricinin ilk karesini çizmesi için kısa bir süre beklenir.
    Timer(const Duration(milliseconds: 600), () {
      final routes = List<String>.of(_pendingTaps);
      _pendingTaps.clear();
      routes.forEach(_taps.add);
    });
  }
}
