import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';

import '../../core/config/app_config.dart';

/// İnternet bağlantısı durumu (eşitleme motoru için soyut arayüz).
abstract class NetworkMonitor {
  /// Şu an internete ulaşılabiliyor mu.
  Future<bool> isOnline();

  /// Bağlantı durumu değiştikçe yayınlar.
  Stream<bool> get onChanged;
}

/// `connectivity_plus` olayları + gerçek erişim denemesi.
///
/// Eklenti yalnızca "bir ağa bağlı mı" sorusunu yanıtlar: Wi-Fi bağlı ama
/// internet yokken çevrimiçi görünür, iOS simülatöründe ise değişiklikleri geç
/// bildirir ya da hiç bildirmez. Bu yüzden karar her zaman [_probe] ile verilir:
/// eklenti olayında hemen, arada da [interval] aralığıyla kısa bir TCP
/// bağlantısı denenir.
class ConnectivityNetworkMonitor implements NetworkMonitor {
  ConnectivityNetworkMonitor({
    Stream<void>? networkEvents,
    Future<bool> Function()? probe,
    this.interval = AppConfig.networkProbeInterval,
  })  : _networkEvents = networkEvents ?? Connectivity().onConnectivityChanged,
        _probe = probe ?? _canReachInternet;

  final Stream<void> _networkEvents;
  final Future<bool> Function() _probe;
  final Duration interval;

  static const Duration _timeout = Duration(seconds: 2);

  @override
  Future<bool> isOnline() => _probe();

  @override
  Stream<bool> get onChanged {
    late final StreamController<bool> controller;
    StreamSubscription<void>? events;
    Timer? timer;
    bool? last;
    var checking = false;

    Future<void> check() async {
      if (checking) return;
      checking = true;
      try {
        final online = await _probe();
        if (!controller.isClosed && online != last) {
          last = online;
          controller.add(online);
        }
      } finally {
        checking = false;
      }
    }

    controller = StreamController<bool>(
      onListen: () {
        events = _networkEvents.listen((_) => check(), onError: (Object _) => check());
        timer = Timer.periodic(interval, (_) => check());
        check();
      },
      onCancel: () async {
        timer?.cancel();
        await events?.cancel();
        await controller.close();
      },
    );
    return controller.stream;
  }

  /// Hedeflerden biri yanıt verirse çevrimiçi. İki farklı hedef denenir ki
  /// birini engelleyen ağlarda uygulama çevrimdışı görünmesin.
  static Future<bool> _canReachInternet() async {
    final results = await Future.wait(AppConfig.networkProbeTargets.map((target) async {
      try {
        final socket = await Socket.connect(target.host, target.port, timeout: _timeout);
        socket.destroy();
        return true;
      } catch (_) {
        return false;
      }
    }));
    return results.contains(true);
  }
}
