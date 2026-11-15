import 'package:bul_getir/data/repositories/report_repository.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_env.dart';

/// `collection(...).doc(...).set(...)` zincirini kaydeden en küçük sahte Firestore.
class _Firestore implements FirebaseFirestore {
  _Firestore({this.error, this.hang = false});
  final Object? error;
  final bool hang;
  final Map<String, Map<String, Object?>> written = {};
  String? lastCollection;

  @override
  CollectionReference<Map<String, dynamic>> collection(String collectionPath) {
    lastCollection = collectionPath;
    return _Collection(this);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

// Firestore referansları "sealed" işaretli; yalnızca bu testteki sahte için uygulanır.
// ignore: subtype_of_sealed_class
class _Collection implements CollectionReference<Map<String, dynamic>> {
  _Collection(this.fs);
  final _Firestore fs;

  @override
  DocumentReference<Map<String, dynamic>> doc([String? path]) => _Doc(fs, path!);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

// ignore: subtype_of_sealed_class
class _Doc implements DocumentReference<Map<String, dynamic>> {
  _Doc(this.fs, this.id);
  final _Firestore fs;
  @override
  final String id;

  @override
  Future<void> set(Map<String, dynamic> data, [SetOptions? options]) async {
    if (fs.hang) return Future<void>.delayed(const Duration(seconds: 5));
    if (fs.error != null) throw fs.error!;
    fs.written[id] = data;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late TestEnv env;
  setUp(() async => env = await TestEnv.create());
  tearDown(() => env.dispose());

  test('şikâyet reports koleksiyonuna ilan + kullanıcı kimliğiyle yazılır', () async {
    final fs = _Firestore();
    final repo = ReportRepository(firestore: fs, auth: env.auth);
    await repo.reportItem(itemId: 'item1', reason: ReportReason.fake.value, note: '  Aynı ilan üç kez açılmış  ');

    expect(fs.lastCollection, 'reports');
    final doc = fs.written['item1_u1']!;
    expect(doc['id'], 'item1_u1');
    expect(doc['itemId'], 'item1');
    expect(doc['reporterId'], 'u1');
    expect(doc['reason'], 'fake');
    expect(doc['note'], 'Aynı ilan üç kez açılmış');
    expect(doc['createdAt'], isA<FieldValue>());
  });

  test('uzun not kısaltılır', () async {
    final fs = _Firestore();
    await ReportRepository(firestore: fs, auth: env.auth)
        .reportItem(itemId: 'i', reason: 'other', note: 'x' * 1000);
    expect((fs.written['i_u1']!['note'] as String).length, ReportRepository.noteMax);
  });

  test('oturum yoksa gönderilmez', () async {
    final anon = await TestEnv.create(uid: null);
    addTearDown(anon.dispose);
    final fs = _Firestore();
    await expectLater(
      ReportRepository(firestore: fs, auth: anon.auth).reportItem(itemId: 'i', reason: 'fake'),
      throwsA(isA<ReportException>()),
    );
    expect(fs.written, isEmpty);
  });

  test('Firestore hatası kullanıcıya uygun mesaja çevrilir', () async {
    final fs = _Firestore(error: FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied'));
    await expectLater(
      ReportRepository(firestore: fs, auth: env.auth).reportItem(itemId: 'i', reason: 'fake'),
      throwsA(isA<ReportException>().having((e) => e.message, 'message', contains('izniniz yok'))),
    );
  });

  test('yanıt gelmezse zaman aşımı hatası verilir', () async {
    final fs = _Firestore(hang: true);
    final repo = ReportRepository(firestore: fs, auth: env.auth, timeout: const Duration(milliseconds: 50));
    await expectLater(
      repo.reportItem(itemId: 'i', reason: 'fake'),
      throwsA(isA<ReportException>().having((e) => e.message, 'message', contains('İnternet'))),
    );
  });
}
