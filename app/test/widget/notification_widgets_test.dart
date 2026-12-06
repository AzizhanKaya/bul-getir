import 'dart:async';

import 'package:bul_getir/core/theme/app_theme.dart';
import 'package:bul_getir/core/widgets/app_icons.dart';
import 'package:bul_getir/data/models/app_notification.dart';
import 'package:bul_getir/data/repositories/notification_repository.dart';
import 'package:bul_getir/features/notifications/notifications_screen.dart';
import 'package:bul_getir/features/notifications/widgets/notification_tile.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

AppNotification _n(String id,
        {NotificationKind kind = NotificationKind.match, DateTime? at, bool read = false, String? related}) =>
    AppNotification(
      id: id,
      kind: kind,
      title: 'Başlık $id',
      body: 'Gövde $id',
      createdAt: at ?? DateTime.now(),
      relatedItemId: related,
      conversationId: kind == NotificationKind.message ? 'c1' : null,
      isRead: read,
    );

/// Bellek içi bildirim deposu (Firebase'siz).
class _FakeNotifications implements NotificationRepository {
  _FakeNotifications(List<AppNotification> initial) : _items = [...initial];

  final List<AppNotification> _items;
  final _controller = StreamController<List<AppNotification>>.broadcast();
  final List<String> deleted = [];

  void _emit() => _controller.add(List.of(_items));

  @override
  Stream<List<AppNotification>> watchAll() async* {
    yield List.of(_items);
    yield* _controller.stream;
  }

  @override
  Future<void> markRead(String id) async {
    final i = _items.indexWhere((n) => n.id == id);
    if (i >= 0) _items[i] = _items[i].copyWith(isRead: true);
    _emit();
  }

  @override
  Future<void> markAllRead() async {
    for (var i = 0; i < _items.length; i++) {
      _items[i] = _items[i].copyWith(isRead: true);
    }
    _emit();
  }

  @override
  Future<void> delete(String id) async {
    deleted.add(id);
    _items.removeWhere((n) => n.id == id);
    _emit();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUpAll(() => initializeDateFormatting('tr_TR'));

  Widget wrap(Widget child, {ThemeData? theme}) =>
      MaterialApp(theme: theme ?? AppTheme.light(), home: Scaffold(body: child));

  group('bildirim satırı', () {
    testWidgets('okunmamışta nokta var, okunmuşta yok', (tester) async {
      await tester.pumpWidget(wrap(Column(children: [
        NotificationTile(notification: _n('a')),
        NotificationTile(notification: _n('b', read: true)),
      ])));
      expect(find.byKey(const ValueKey('unread-dot')), findsOneWidget);
      expect(find.text('Başlık a'), findsOneWidget);
      expect(find.text('Gövde b'), findsOneWidget);
    });

    testWidgets('türe göre ikon ve renk; çivit yalnızca eşleşmede', (tester) async {
      await tester.pumpWidget(wrap(Column(children: [
        NotificationTile(notification: _n('m')),
        NotificationTile(notification: _n('c', kind: NotificationKind.message)),
        NotificationTile(notification: _n('t', kind: NotificationKind.tagScan)),
        NotificationTile(notification: _n('s', kind: NotificationKind.system)),
      ])));
      Icon icon(IconData d) => tester.widget<Icon>(find.byIcon(d));
      final p = AppPalette.light;
      expect(icon(AppIcons.match).color, p.match);
      expect(icon(AppIcons.chatFill).color, p.tint);
      expect(icon(AppIcons.qr).color, p.found);
      expect(icon(AppIcons.info).color, p.secondaryLabel);
    });

    testWidgets('koyu görünümde de anlam renkleri', (tester) async {
      await tester.pumpWidget(wrap(NotificationTile(notification: _n('m')), theme: AppTheme.dark()));
      await tester.pumpAndSettle();
      expect(tester.widget<Icon>(find.byIcon(AppIcons.match)).color, AppPalette.dark.match);
    });
  });

  group('Bildirimler ekranı', () {
    late _FakeNotifications repo;

    Widget screen() {
      final router = GoRouter(
        initialLocation: '/notifications',
        routes: [
          GoRoute(path: '/notifications', builder: (_, _) => const NotificationsScreen()),
          GoRoute(path: '/items/:id', builder: (_, s) => Text('ilan ${s.pathParameters['id']}')),
          GoRoute(path: '/chats/:id', builder: (_, s) => Text('sohbet ${s.pathParameters['id']}')),
        ],
      );
      return Provider<NotificationRepository>.value(
        value: repo,
        child: MaterialApp.router(theme: AppTheme.light(), routerConfig: router),
      );
    }

    testWidgets('boş durum', (tester) async {
      repo = _FakeNotifications(const []);
      await tester.pumpWidget(screen());
      await tester.pumpAndSettle();
      expect(find.text('Henüz bildirim yok'), findsOneWidget);
      expect(find.text('Tümünü okundu sayın'), findsNothing);
    });

    testWidgets('güne göre gruplar ve tümünü okundu sayar', (tester) async {
      final now = DateTime.now();
      repo = _FakeNotifications([
        _n('a', at: now),
        _n('b', at: now.subtract(const Duration(days: 1)), read: true),
      ]);
      await tester.pumpWidget(screen());
      await tester.pumpAndSettle();
      expect(find.text('BUGÜN'), findsOneWidget);
      expect(find.text('DÜN'), findsOneWidget);
      expect(find.byKey(const ValueKey('unread-dot')), findsOneWidget);

      await tester.tap(find.text('Tümünü okundu sayın'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('unread-dot')), findsNothing);
      final button = tester.widget<TextButton>(find.widgetWithText(TextButton, 'Tümünü okundu sayın'));
      expect(button.onPressed, isNull);
    });

    testWidgets('dokununca okundu sayar ve ilgili ilanı açar', (tester) async {
      repo = _FakeNotifications([_n('a', related: 'x1')]);
      await tester.pumpWidget(screen());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Başlık a'));
      await tester.pumpAndSettle();
      expect(find.text('ilan x1'), findsOneWidget);
      expect(repo._items.single.isRead, isTrue);
    });

    testWidgets('kaydırarak silinir', (tester) async {
      repo = _FakeNotifications([_n('a'), _n('b')]);
      await tester.pumpWidget(screen());
      await tester.pumpAndSettle();
      await tester.drag(find.text('Başlık a'), const Offset(-600, 0));
      await tester.pumpAndSettle();
      expect(find.text('Başlık a'), findsNothing);
      expect(find.text('Başlık b'), findsOneWidget);
      expect(repo.deleted, ['a']);
    });
  });
}
