import 'dart:async';

import 'package:bul_getir/core/theme/app_theme.dart';
import 'package:bul_getir/data/models/app_user.dart';
import 'package:bul_getir/data/models/item.dart' show SyncStatus;
import 'package:bul_getir/data/models/qr_tag.dart';
import 'package:bul_getir/data/repositories/auth_controller.dart';
import 'package:bul_getir/data/repositories/tag_repository.dart';
import 'package:bul_getir/features/tags/tag_detail_screen.dart';
import 'package:bul_getir/features/tags/tag_form_screen.dart';
import 'package:bul_getir/features/tags/tag_found_screen.dart';
import 'package:bul_getir/features/tags/tags_screen.dart';
import 'package:bul_getir/features/tags/widgets/tag_qr.dart';
import 'package:bul_getir/features/tags/widgets/tag_sticker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'auth_profile_fakes.dart';

QrTag _tag(String id, {String owner = 'u2', bool active = true, String note = '', SyncStatus? sync}) => QrTag(
      id: id,
      ownerId: owner,
      ownerName: 'Ayşe Yılmaz',
      label: 'Siyah sırt çantası',
      note: note,
      category: 'bag',
      createdAt: DateTime(2026, 12, 11),
      isActive: active,
      syncStatus: sync ?? SyncStatus.synced,
    );

class _FakeTags extends Fake implements TagRepository {
  _FakeTags({this.tags = const [], this.found});

  final List<QrTag> tags;
  final QrTag? found;
  final created = <String>[];

  @override
  Stream<List<QrTag>> watchMyTags() => Stream.value(tags);

  @override
  Stream<QrTag?> watchLocal(String id) => Stream.value(tags.where((t) => t.id == id).firstOrNull);

  @override
  Future<QrTag?> getLocal(String id) async => tags.where((t) => t.id == id).firstOrNull;

  @override
  Future<QrTag?> fetchTag(String id) async => found;

  @override
  Future<QrTag> create({required String label, String note = '', String category = 'other'}) async {
    created.add('$label|$note|$category');
    return _tag('new123456789');
  }
}

void main() {
  setUpAll(() => initializeDateFormatting('tr_TR'));

  Widget app(TagRepository repo, String location, {AuthController? auth}) {
    final router = GoRouter(
      initialLocation: location,
      routes: [
        GoRoute(path: '/tags', builder: (_, _) => const TagsScreen()),
        GoRoute(path: '/tags/new', builder: (_, _) => const TagFormScreen()),
        GoRoute(path: '/tags/:id', builder: (_, s) => TagDetailScreen(tagId: s.pathParameters['id']!)),
        GoRoute(path: '/tag/:id', builder: (_, s) => TagFoundScreen(tagId: s.pathParameters['id']!)),
        GoRoute(path: '/scan', builder: (_, _) => const Text('okut')),
      ],
    );
    Widget child = Provider<TagRepository>.value(
      value: repo,
      child: MaterialApp.router(theme: AppTheme.light(), routerConfig: router),
    );
    if (auth != null) child = ChangeNotifierProvider<AuthController>.value(value: auth, child: child);
    return child;
  }

  group('QR etiketlerim', () {
    testWidgets('boş durum ve oluşturma düğmesi', (tester) async {
      await tester.pumpWidget(app(_FakeTags(), '/tags'));
      await tester.pumpAndSettle();
      expect(find.text('QR etiketlerim'), findsWidgets);
      expect(find.text('Henüz etiketiniz yok'), findsOneWidget);
      expect(find.text('Etiket oluşturun'), findsOneWidget);
    });

    testWidgets('etiketler gruplu listede, açıklama altta', (tester) async {
      await tester.pumpWidget(app(
        _FakeTags(tags: [_tag('aaaaaaaa'), _tag('bbbbbbbb', active: false), _tag('cccccccc', sync: SyncStatus.pending)]),
        '/tags',
      ));
      await tester.pumpAndSettle();
      expect(find.byType(TagTile), findsNWidgets(3));
      expect(find.byType(TagQrThumbnail), findsNWidgets(3));
      expect(find.text('Devre dışı · 11 Aralık 2026'), findsOneWidget);
      expect(find.text(TagsScreen.explainer), findsOneWidget);
    });
  });

  group('Etiket formu', () {
    testWidgets('ad yazılınca Kaydet etkinleşir ve etiket oluşturulur', (tester) async {
      final repo = _FakeTags(tags: [_tag('new123456789')]);
      await tester.pumpWidget(app(repo, '/tags/new'));
      await tester.pumpAndSettle();
      TextButton save() => tester.widget<TextButton>(find.widgetWithText(TextButton, 'Kaydet'));
      expect(save().onPressed, isNull);
      expect(find.text('Vazgeç'), findsOneWidget);

      await tester.enterText(find.byType(EditableText).first, 'Siyah sırt çantası');
      await tester.pump();
      expect(save().onPressed, isNotNull);
      await tester.tap(find.text('Çanta'));
      await tester.pump();
      await tester.tap(find.text('Kaydet'));
      await tester.pumpAndSettle();
      expect(repo.created, ['Siyah sırt çantası||bag']);
      expect(find.byType(TagSticker), findsOneWidget);
    });
  });

  group('Etiket ayrıntısı', () {
    testWidgets('Cüzdan kartı, paylaşma, düzenleme ve bağlantı', (tester) async {
      await tester.pumpWidget(app(_FakeTags(tags: [_tag('abc234defg56', note: 'Lütfen yazın.')]), '/tags/abc234defg56'));
      await tester.pumpAndSettle();
      expect(find.byType(TagSticker), findsOneWidget);
      expect(find.text('Lütfen yazın.'), findsOneWidget);
      expect(find.text('Paylaşın'), findsOneWidget);
      expect(find.text('Düzenleyin'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('bulgetir://app/tag/abc234defg56'), 200);
      expect(find.text('bulgetir://app/tag/abc234defg56'), findsOneWidget);
    });

    testWidgets('devre dışı ve bekleyen etiket uyarısı', (tester) async {
      await tester.pumpWidget(app(
        _FakeTags(tags: [_tag('abc234defg56', active: false, sync: SyncStatus.pending)]),
        '/tags/abc234defg56',
      ));
      await tester.pumpAndSettle();
      expect(find.text('Etiket devre dışı'), findsOneWidget);
      expect(find.text('İnternet gelince kaydedilecek'), findsOneWidget);
    });
  });

  group('Okutulan etiket', () {
    final me = FakeAuthController(user: const AppUser(id: 'me', name: 'Azizhan Kaya', email: 'a@ogr.iuc.edu.tr'));

    testWidgets('başkasının etiketi: sahibi, not ve haber verme', (tester) async {
      await tester.pumpWidget(app(_FakeTags(found: _tag('x1234567', note: 'Ödül var.')), '/tag/x1234567', auth: me));
      await tester.pumpAndSettle();
      expect(find.text('Bu eşyanın sahibi var'), findsOneWidget);
      expect(find.text('Sahibi: Ayşe'), findsOneWidget);
      expect(find.text('Ödül var.'), findsOneWidget);
      expect(find.text(TagFoundScreen.defaultMessage), findsOneWidget);
      expect(find.text('Sahibine haber verin'), findsOneWidget);
    });

    testWidgets('kendi etiketi', (tester) async {
      await tester.pumpWidget(app(_FakeTags(found: _tag('x1234567', owner: 'me')), '/tag/x1234567', auth: me));
      await tester.pumpAndSettle();
      expect(find.text('Bu etiket sizin'), findsOneWidget);
      expect(find.text('Etiketi görüntüleyin'), findsOneWidget);
    });

    testWidgets('bulunamadı', (tester) async {
      await tester.pumpWidget(app(_FakeTags(), '/tag/x1234567', auth: me));
      await tester.pumpAndSettle();
      expect(find.text('Etiket bulunamadı'), findsOneWidget);
      await tester.tap(find.text('Başka kod okutun'));
      await tester.pumpAndSettle();
      expect(find.text('okut'), findsOneWidget);
    });
  });
}
