import 'dart:async';

import 'package:bul_getir/data/sync/network_monitor.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const interval = Duration(milliseconds: 20);
  Future<void> wait([int ms = 90]) => Future<void>.delayed(Duration(milliseconds: ms));

  test('eklenti olay göndermese de kopma ve geri gelme bildirilir', () async {
    var reachable = true;
    final monitor = ConnectivityNetworkMonitor(
        networkEvents: const Stream.empty(), probe: () async => reachable, interval: interval);
    final seen = <bool>[];
    final sub = monitor.onChanged.listen(seen.add);
    await wait();
    reachable = false;
    await wait();
    reachable = true;
    await wait();
    await sub.cancel();
    expect(seen, [true, false, true]);
  });

  test('eklenti olayı aralığı beklemeden denetim başlatır', () async {
    var reachable = true;
    final events = StreamController<void>();
    final monitor = ConnectivityNetworkMonitor(
        networkEvents: events.stream, probe: () async => reachable, interval: const Duration(hours: 1));
    final seen = <bool>[];
    final sub = monitor.onChanged.listen(seen.add);
    await wait(10);
    reachable = false;
    events.add(null);
    await wait(10);
    await sub.cancel();
    await events.close();
    expect(seen, [true, false]);
  });

  test('dinleme bitince denetim durur', () async {
    var probes = 0;
    final monitor = ConnectivityNetworkMonitor(
        networkEvents: const Stream.empty(), probe: () async => ++probes > 0, interval: interval);
    await (monitor.onChanged.listen((_) {})).cancel();
    final after = probes;
    await wait();
    expect(probes, after);
  });
}
