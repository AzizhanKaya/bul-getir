import 'dart:async';

import 'package:uuid/uuid.dart';

import '../../features/matching/matcher.dart';
import '../local/item_dao.dart';
import '../local/local_photo_store.dart';
import '../models/item.dart';
import '../sync/sync_service.dart';
import 'auth_controller.dart';

/// İlanlara tek erişim noktası (Repository katmanı).
///
/// Okuma her zaman SQLite'tan yapılır. Yazma önce SQLite'a
/// `sync_status = pending` olarak yapılır, sonra [SyncService] tetiklenir;
/// böylece uygulama internetsiz de çalışır.
class ItemRepository {
  ItemRepository({
    required ItemDao dao,
    required SyncService sync,
    required AuthController auth,
    required LocalPhotoStore photos,
    ItemMatcher matcher = const ItemMatcher(),
  })  : _dao = dao,
        _sync = sync,
        _auth = auth,
        _photos = photos,
        _matcher = matcher;

  final ItemDao _dao;
  final SyncService _sync;
  final AuthController _auth;
  final LocalPhotoStore _photos;
  final ItemMatcher _matcher;

  static const _uuid = Uuid();

  ItemDao get dao => _dao;
  LocalPhotoStore get photos => _photos;

  // ---------------------------------------------------------------- Okuma

  Stream<List<Item>> watchItems(ItemQuery query) => _dao.watch(query);

  Stream<Item?> watchItem(String id) => _dao.watchById(id);

  /// Önce yerelde arar; yoksa sunucudan getirip önbelleğe alır.
  Future<Item?> getItem(String id) async {
    final local = await _dao.getById(id);
    if (local != null) return local;
    final remote = await _sync.fetchItem(id);
    if (remote != null) {
      final applied = await _dao.upsertFromServer([remote]);
      for (final path in applied.stalePhotoPaths) {
        await _photos.delete(path);
      }
    }
    return remote;
  }

  Stream<List<Item>> watchMyItems() =>
      _dao.watch(ItemQuery(ownerId: _auth.uid, sort: ItemSort.newest));

  Stream<List<Item>> watchDrafts() => _dao.watchDrafts(_auth.uid);

  Stream<int> watchPendingCount() => _dao.watchPendingCount();

  // ---------------------------------------------------------------- Yazma

  /// Boş bir ilan şablonu (form ekranı için).
  Item newItem(ItemType type) {
    final now = DateTime.now();
    final user = _auth.user;
    return Item(
      id: _uuid.v4(),
      type: type,
      title: '',
      category: 'other',
      eventDate: now,
      ownerId: user?.id ?? '',
      ownerName: user?.name ?? '',
      createdAt: now,
      updatedAt: now,
      isDraft: true,
    );
  }

  /// İlanı kaydeder. [asDraft] ise yalnızca cihazda taslak olarak tutulur ve
  /// sunucuya gönderilmez. [newPhotoPath] verilirse fotoğraf kalıcı klasöre
  /// kopyalanır ve eski uzak fotoğraf adresi temizlenir (yeniden yüklenir).
  ///
  /// Taslak (veya hiç kaydedilmemiş ilan) yayımlanınca `createdAt` yayın anı
  /// olur; böylece "En yeni" sıralamasında taslağın açıldığı güne düşmez.
  /// Olay tarihi kullanıcının seçtiği gibi kalır.
  Future<Item> save(Item item, {bool asDraft = false, String? newPhotoPath, bool removePhoto = false}) async {
    final now = DateTime.now();
    final stored = await _dao.getById(item.id);
    final publishing = !asDraft && (stored?.isDraft ?? item.isDraft);
    var next = item.copyWith(
      createdAt: publishing ? now : null,
      updatedAt: now,
      isDraft: asDraft,
      syncStatus: SyncStatus.pending,
      ownerId: item.ownerId.isEmpty ? _auth.uid : item.ownerId,
      ownerName: item.ownerName.isEmpty ? (_auth.user?.name ?? '') : item.ownerName,
    );
    if (removePhoto) {
      await _photos.delete(item.localPhotoPath);
      next = next.copyWith(clearPhoto: true);
    }
    if (newPhotoPath != null) {
      final rel = await _photos.save(newPhotoPath, item.id);
      if (item.localPhotoPath != null && item.localPhotoPath != rel) {
        await _photos.delete(item.localPhotoPath);
      }
      next = next.copyWith(clearPhoto: true).copyWith(localPhotoPath: rel);
    }
    await _dao.upsert(next);
    if (!asDraft) unawaited(_sync.requestSync());
    return next;
  }

  /// İlanı siler. Taslaklar doğrudan silinir; diğerleri `is_deleted = 1`
  /// olarak işaretlenip eşitleme kuyruğuna alınır. Eşitleme motoru
  /// Firestore'a `deleted: true` yazdıktan sonra yerel kaydı tamamen kaldırır.
  Future<void> delete(Item item) async {
    final current = await _dao.getById(item.id) ?? item;
    if (current.isDraft) {
      await _photos.delete(current.localPhotoPath);
      await _dao.hardDelete(current.id);
      return;
    }
    await _dao.upsert(current.copyWith(
      isDeleted: true,
      syncStatus: SyncStatus.pending,
      updatedAt: DateTime.now(),
    ));
    unawaited(_sync.requestSync());
  }

  /// "Teslim edildi" / yeniden aç.
  Future<void> setStatus(Item item, ItemStatus status) async {
    final current = await _dao.getById(item.id) ?? item;
    await _dao.upsert(current.copyWith(
      status: status,
      syncStatus: SyncStatus.pending,
      updatedAt: DateTime.now(),
    ));
    unawaited(_sync.requestSync());
  }

  // ------------------------------------------------------------ Favoriler

  Stream<bool> watchIsFavorite(String itemId) => _dao.watchIsFavorite(_auth.uid, itemId);

  Future<bool> toggleFavorite(String itemId) => _dao.toggleFavorite(_auth.uid, itemId);

  Stream<List<Item>> watchFavorites() => _dao.watchFavorites(_auth.uid);

  // ---------------------------------------------------------- Eşleştirme

  /// Yerel önbellekteki karşı türden açık ilanlar arasında benzerlerini bulur.
  Future<List<MatchResult>> findMatches(Item item, {int limit = 5}) async {
    final candidates = await _dao.openItemsOfType(item.type.opposite);
    return _matcher.findMatches(item, candidates, limit: limit);
  }

  // -------------------------------------------------------- Arama geçmişi

  Stream<List<String>> watchRecentSearches() => _dao.watchRecentSearches();
  Future<void> addSearch(String query) => _dao.addSearch(query);
  Future<void> clearSearches() => _dao.clearSearches();

  /// Aşağı çek-yenile.
  Future<void> refresh() => _sync.refresh();
}
