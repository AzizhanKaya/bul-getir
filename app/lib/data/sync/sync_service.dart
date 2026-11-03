import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/item.dart';

/// Eşitleme durumu (arayüzde çevrimdışı şeridi ve "eşitleniyor" göstergesi için).
enum SyncPhase { idle, syncing, offline, error }

@immutable
class SyncState {
  const SyncState({this.phase = SyncPhase.idle, this.lastSyncedAt, this.message});

  final SyncPhase phase;
  final DateTime? lastSyncedAt;
  final String? message;

  bool get isOffline => phase == SyncPhase.offline;
  bool get isSyncing => phase == SyncPhase.syncing;

  SyncState copyWith({SyncPhase? phase, DateTime? lastSyncedAt, String? message}) => SyncState(
        phase: phase ?? this.phase,
        lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
        message: message,
      );
}

/// SQLite ⇄ Firestore eşitleme motoru.
///
/// Akış: Arayüz → `ItemRepository` → SQLite (`sync_status = pending`) →
/// [requestSync] → bekleyen kayıtlar Firestore'a gönderilir (fotoğraf önce
/// yüklenir) → `synced` işaretlenir. Firestore'daki değişiklikler gerçek
/// zamanlı dinlenip SQLite'a yazılır. Sunucudaki kayıt esas alınır; yerelde
/// gönderilmemiş değişiklik varsa önce o gönderilir.
abstract class SyncService {
  ValueListenable<SyncState> get state;

  /// İnternet bağlantısı var mı.
  bool get isOnline;

  /// Sunucuya başarıyla gönderilen ilanlar (eşleştirme bu akışı dinler).
  /// `bool` değeri ilanın ilk kez gönderilip gönderilmediğini belirtir.
  Stream<({Item item, bool isNew})> get pushedItems;

  /// Oturum açılınca çağrılır: dinleyicileri başlatır, ilk eşitlemeyi yapar.
  Future<void> start(String uid);

  /// Oturum kapanınca çağrılır: dinleyicileri durdurur.
  Future<void> stop();

  /// Bekleyen değişiklikleri hemen göndermeyi dener (çevrimdışıysa sıraya alır).
  Future<void> requestSync();

  /// Aşağı çek-yenile: sunucudan son ilanları tekrar çeker.
  Future<void> refresh();

  /// Yerelde olmayan tek bir ilanı sunucudan getirir (bildirim/derin bağlantı için).
  Future<Item?> fetchItem(String id);
}

/// Firebase olmadan çalışan eşitleme (birim testleri ve çevrimdışı demo için).
class LocalOnlySyncService implements SyncService {
  final ValueNotifier<SyncState> _state = ValueNotifier(const SyncState());
  final StreamController<({Item item, bool isNew})> _pushed = StreamController.broadcast();

  @override
  ValueListenable<SyncState> get state => _state;
  @override
  bool get isOnline => false;
  @override
  Stream<({Item item, bool isNew})> get pushedItems => _pushed.stream;
  @override
  Future<void> start(String uid) async {}
  @override
  Future<void> stop() async {}
  @override
  Future<void> requestSync() async {}
  @override
  Future<void> refresh() async {}
  @override
  Future<Item?> fetchItem(String id) async => null;
}
