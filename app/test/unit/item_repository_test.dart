import 'package:bul_getir/data/models/item.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_env.dart';

void main() {
  late TestEnv env;

  setUp(() async => env = await TestEnv.create());
  tearDown(() => env.dispose());

  final old = DateTime(2026, 11, 1, 9);
  final event = DateTime(2026, 10, 30, 14);

  Item draft() => env.repo
      .newItem(ItemType.lost)
      .copyWith(title: 'Siyah cüzdan', category: 'wallet', eventDate: event, createdAt: old, updatedAt: old);

  test('taslak yayımlanınca oluşturulma zamanı yayın anı olur, olay tarihi korunur', () async {
    final saved = await env.repo.save(draft(), asDraft: true);
    expect(saved.createdAt, old, reason: 'taslak kaydı oluşturulma zamanını değiştirmez');

    final before = DateTime.now();
    final published = await env.repo.save(saved);
    expect(published.isDraft, isFalse);
    expect(published.createdAt.isBefore(before), isFalse);
    expect(published.eventDate, event);
    expect((await env.dao.getById(saved.id))?.createdAt.millisecondsSinceEpoch,
        published.createdAt.millisecondsSinceEpoch);
  });

  test('yayımlanmış ilan düzenlenince oluşturulma zamanı değişmez', () async {
    final item = testItem('a', date: old);
    await env.dao.upsert(item);
    final edited = await env.repo.save(item.copyWith(title: 'Kahverengi cüzdan'));
    expect(edited.createdAt, old);
    expect(edited.title, 'Kahverengi cüzdan');
  });
}
