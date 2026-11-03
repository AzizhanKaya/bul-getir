import 'package:bul_getir/data/local/app_database.dart';
import 'package:bul_getir/data/local/item_dao.dart';
import 'package:bul_getir/data/models/item.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Item _item(String id, {ItemType type = ItemType.lost, String title = 'Kulaklık', String category = 'electronics',
    SyncStatus sync = SyncStatus.synced, bool draft = false, DateTime? date, String owner = 'u1'}) {
  final d = date ?? DateTime(2026, 12, 10);
  return Item(id: id, type: type, title: title, category: category, eventDate: d, ownerId: owner,
      createdAt: d, updatedAt: d, syncStatus: sync, isDraft: draft);
}

void main() {
  late AppDatabase db;
  late ItemDao dao;

  setUpAll(sqfliteFfiInit);

  setUp(() async {
    db = await AppDatabase.open(path: inMemoryDatabasePath, factory: databaseFactoryFfi);
    dao = ItemDao(db);
  });

  tearDown(() => db.close());

  test('ekleme ve id ile okuma', () async {
    await dao.upsert(_item('1'));
    final got = await dao.getById('1');
    expect(got?.title, 'Kulaklık');
    expect(got?.type, ItemType.lost);
  });

  test('tür, kategori ve metin filtresi (Türkçe sadeleştirme)', () async {
    await dao.upsert(_item('1', title: 'Beyaz kulaklık'));
    await dao.upsert(_item('2', title: 'Siyah cüzdan', category: 'wallet'));
    await dao.upsert(_item('3', type: ItemType.found, title: 'Kulaklık'));
    expect((await dao.query(const ItemQuery(type: ItemType.lost))).length, 2);
    expect((await dao.query(const ItemQuery(categories: {'wallet'}))).single.id, '2');
    final r = await dao.query(const ItemQuery(type: ItemType.lost, text: 'kulaklik'));
    expect(r.single.id, '1');
  });

  test('tarih aralığı filtresi', () async {
    await dao.upsert(_item('1', date: DateTime(2026, 12, 1)));
    await dao.upsert(_item('2', date: DateTime(2026, 12, 10)));
    final r = await dao.query(ItemQuery(from: DateTime(2026, 12, 5), to: DateTime(2026, 12, 10)));
    expect(r.single.id, '2');
  });

  test('taslaklar listede görünmez, bekleyenler sayılır', () async {
    await dao.upsert(_item('1', draft: true));
    await dao.upsert(_item('2', sync: SyncStatus.pending));
    expect((await dao.query(const ItemQuery())).map((e) => e.id), ['2']);
    expect((await dao.drafts('u1')).single.id, '1');
    expect((await dao.pending()).single.id, '2');
  });

  test('sunucudan gelen kayıt yerel bekleyen değişikliğin üzerine yazmaz', () async {
    await dao.upsert(_item('1', title: 'Yerel başlık', sync: SyncStatus.pending));
    await dao.upsertFromServer([_item('1', title: 'Sunucu başlığı')]);
    expect((await dao.getById('1'))?.title, 'Yerel başlık');
  });

  test('sunucuda silinen kayıt yerelden kalkar', () async {
    await dao.upsert(_item('1'));
    await dao.upsertFromServer([_item('1').copyWith(isDeleted: true)]);
    expect(await dao.getById('1'), isNull);
  });

  test('favori ekle/çıkar', () async {
    await dao.upsert(_item('1'));
    expect(await dao.toggleFavorite('u1', '1'), isTrue);
    expect((await dao.favorites('u1')).single.id, '1');
    expect(await dao.toggleFavorite('u1', '1'), isFalse);
    expect(await dao.favorites('u1'), isEmpty);
  });

  test('watch akışı değişiklikte yeniden yayınlar', () async {
    final stream = dao.watch(const ItemQuery());
    final expectation = expectLater(
      stream.map((l) => l.length),
      emitsInOrder([0, 1]),
    );
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await dao.upsert(_item('1'));
    await expectation;
  });

  test('arama geçmişi en fazla 10 kayıt tutar', () async {
    for (var i = 0; i < 12; i++) {
      await dao.addSearch('arama $i');
    }
    final r = await dao.recentSearches();
    expect(r.length, 10);
    expect(r.first, 'arama 11');
  });
}
