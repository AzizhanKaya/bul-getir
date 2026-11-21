import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';

/// İnternet bağlantısı durumu (eşitleme motoru için soyut arayüz).
abstract class NetworkMonitor {
  /// Şu an bir ağa bağlı mı.
  Future<bool> isOnline();

  /// Bağlantı durumu değiştikçe yayınlar.
  Stream<bool> get onChanged;
}

/// `connectivity_plus` ile ağ durumu. Wi-Fi/mobil/ethernet vb. herhangi bir
/// bağlantı "çevrimiçi" sayılır; gerçek erişilebilirlik istek zaman
/// aşımlarıyla anlaşılır.
class ConnectivityNetworkMonitor implements NetworkMonitor {
  ConnectivityNetworkMonitor([Connectivity? connectivity]) : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;

  static bool hasNetwork(List<ConnectivityResult> results) =>
      results.any((r) => r != ConnectivityResult.none);

  @override
  Future<bool> isOnline() async {
    try {
      return hasNetwork(await _connectivity.checkConnectivity().timeout(const Duration(seconds: 3)));
    } catch (_) {
      // Eklenti yanıt vermezse çevrimiçi varsayılır; istekler zaman aşımıyla korunur.
      return true;
    }
  }

  @override
  Stream<bool> get onChanged => _connectivity.onConnectivityChanged.map(hasNetwork).distinct();
}
