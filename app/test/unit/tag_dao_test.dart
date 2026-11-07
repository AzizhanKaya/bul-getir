import 'package:bul_getir/data/local/app_database.dart';
import 'package:bul_getir/data/local/tag_dao.dart';
import 'package:bul_getir/data/models/item.dart' show SyncStatus;
import 'package:bul_getir/data/models/qr_tag.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

QrTag _tag(
  String id, {
  String owner = 'u1',
  String label = 'Siyah sırt çantası',
  SyncStatus sync = SyncStatus.synced,
  DateTime? created,
  bool active = true,
  bool deleted = false,
}) => QrTag(
  id: id,
  ownerId: owner,
  ownerName: 'Azizhan Kaya',
  label: label,
  note: 'Bulursan yaz',
  category: 'bag',
  createdAt: created ?? DateTime(2026, 12, 10),
  isActive: active,
  syncStatus: sync,
  isDeleted: deleted,
);

void main() {
  late AppDatabase db;
  late TagDao dao;

  setUpAll(sqfliteFfiInit);

  setUp(() async {
    db = await AppDatabase.open(path: inMemoryDatabasePath, factory: databaseFactoryFfi);
    dao = TagDao(db);
  });

  tearDown(() => db.close());

  test('ekleme ve id ile okuma (tüm alanlar korunur)', () async {
    await dao.upsert(_tag('t1', active: false, sync: SyncStatus.pending));
    final got = await dao.getById('t1');
    expect(got, isNotNull);
    expect(got!.label, 'Siyah sırt çantası');
    expect(got.note, 'Bulursan yaz');
    expect(got.category, 'bag');
    expect(got.ownerName, 'Azizhan Kaya');
    expect(got.isActive, isFalse);
    expect(got.syncStatus, SyncStatus.pending);
    expect(got.createdAt, DateTime(2026, 12, 10));
  });

  test('kullanıcının etiketleri: en yeni önce, silinenler ve başkalarınınki hariç', () async {
    await dao.upsert(_tag('eski', created: DateTime(2026, 12, 1)));
    await dao.upsert(_tag('yeni', created: DateTime(2026, 12, 12)));
    await dao.upsert(_tag('orta', created: DateTime(2026, 12, 5)));
    await dao.upsert(_tag('silinen', created: DateTime(2026, 12, 13), deleted: true, sync: SyncStatus.pending));
    await dao.upsert(_tag('baska', owner: 'u2', created: DateTime(2026, 12, 14)));
    final mine = await dao.byOwner('u1');
    expect(mine.map((t) => t.id), ['yeni', 'orta', 'eski']);
  });

  test('bekleyenler: senkron olmayanlar (silinmeyi bekleyenler dahil), eskiden yeniye', () async {
    await dao.upsert(_tag('a', created: DateTime(2026, 12, 3), sync: SyncStatus.pending));
    await dao.upsert(_tag('b', created: DateTime(2026, 12, 1), sync: SyncStatus.error));
    await dao.upsert(_tag('c'));
    await dao.upsert(_tag('d', created: DateTime(2026, 12, 2), sync: SyncStatus.pending, deleted: true));
    await dao.upsert(_tag('e', owner: 'u2', sync: SyncStatus.pending));
    expect((await dao.pending(ownerId: 'u1')).map((t) => t.id), ['b', 'd', 'a']);
    expect((await dao.pending()).length, 4);
  });

  test('sunucudan gelen kayıt yerel bekleyen değişikliğin üzerine yazmaz', () async {
    await dao.upsert(_tag('t1', label: 'Yerel ad', sync: SyncStatus.pending));
    await dao.upsertFromServer([_tag('t1', label: 'Sunucu adı')]);
    final got = await dao.getById('t1');
    expect(got?.label, 'Yerel ad');
    expect(got?.syncStatus, SyncStatus.pending);
  });

  test('sunucudan gelen kayıt eşitlenmiş yerel kaydı günceller ve synced yazar', () async {
    await dao.upsert(_tag('t1', label: 'Eski ad'));
    final n = await dao.upsertFromServer([_tag('t1', label: 'Yeni ad', sync: SyncStatus.pending), _tag('t2')]);
    expect(n, 2);
    expect((await dao.getById('t1'))?.label, 'Yeni ad');
    expect((await dao.getById('t1'))?.syncStatus, SyncStatus.synced);
    expect((await dao.getById('t2'))?.syncStatus, SyncStatus.synced);
  });

  test('sunucuda silinen kayıt yerelden kalkar, yerelde olmayan silinmiş kayıt eklenmez', () async {
    await dao.upsert(_tag('t1'));
    await dao.upsertFromServer([_tag('t1', deleted: true), _tag('t2', deleted: true)]);
    expect(await dao.getById('t1'), isNull);
    expect(await dao.getById('t2'), isNull);
  });

  test('markSynced yalnızca gönderilen içerik hâlâ aynıysa işaretler', () async {
    final pushed = _tag('t1', sync: SyncStatus.pending);
    await dao.upsert(pushed);
    // Gönderim sürerken kullanıcı adı değiştirdi.
    await dao.upsert(pushed.copyWith(label: 'Lacivert çanta'));
    expect(await dao.markSynced(pushed), isFalse);
    expect((await dao.getById('t1'))?.syncStatus, SyncStatus.pending);

    final latest = (await dao.getById('t1'))!;
    expect(await dao.markSynced(latest), isTrue);
    expect((await dao.getById('t1'))?.syncStatus, SyncStatus.synced);
  });

  test('setSyncStatus ve hardDelete', () async {
    await dao.upsert(_tag('t1', sync: SyncStatus.pending));
    await dao.setSyncStatus('t1', SyncStatus.error);
    expect((await dao.getById('t1'))?.syncStatus, SyncStatus.error);
    await dao.hardDelete('t1');
    expect(await dao.getById('t1'), isNull);
  });

  test('watchByOwner değişiklikte yeniden yayınlar', () async {
    final expectation = expectLater(dao.watchByOwner('u1').map((l) => l.length), emitsInOrder([0, 1, 0]));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await dao.upsert(_tag('t1'));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await dao.upsert(_tag('t1', deleted: true, sync: SyncStatus.pending));
    await expectation;
  });

  test('watchById silinen etiket için null yayınlar', () async {
    await dao.upsert(_tag('t1'));
    final expectation = expectLater(dao.watchById('t1').map((t) => t?.id), emitsInOrder(['t1', null]));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await dao.upsert(_tag('t1', deleted: true, sync: SyncStatus.pending));
    await expectation;
  });

  test('oturum kapanınca etiketler temizlenir', () async {
    await dao.upsert(_tag('t1'));
    await db.clearUserData();
    expect(await dao.byOwner('u1'), isEmpty);
  });
}
