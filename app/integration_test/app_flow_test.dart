// Uçtan uca test: gerçek uygulamayı iOS simülatöründe Firebase Emulator
// Suite'e karşı çalıştırır.
//
// Hazırlık (depo kökünde):
//   firebase emulators:start --only auth,firestore,storage --project demo-bul-getir
//   node scripts/seed_emulator.mjs --reset
//
// Çalıştırma (app/ içinde, temiz kurulum önerilir):
//   flutter test integration_test/app_flow_test.dart -d <simülatör> --dart-define=USE_EMULATOR=true
import 'package:bul_getir/features/items/item_form_screen.dart';
import 'package:bul_getir/main.dart' as app;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

/// [finder] görünene kadar kare kare ilerler (sürekli animasyonlar
/// yüzünden `pumpAndSettle` zaman aşımına uğrayabileceği için).
Future<void> pumpUntil(WidgetTester tester, Finder finder,
    {Duration timeout = const Duration(seconds: 20)}) async {
  final end = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(end)) {
    await tester.pump(const Duration(milliseconds: 100));
    if (finder.evaluate().isNotEmpty) return;
  }
  throw TestFailure('Zaman aşımı: $finder bulunamadı');
}

Future<void> pumpFor(WidgetTester tester, Duration d) async {
  final end = DateTime.now().add(d);
  while (DateTime.now().isBefore(end)) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('giriş, liste, arama, eşleşme, ilan yayınlama ve eşitleme', (tester) async {
    await app.main();
    await pumpFor(tester, const Duration(seconds: 2));

    // 1) Tanıtım ekranı (ilk açılış) → atla
    if (find.text('Atla').evaluate().isNotEmpty) {
      await tester.tap(find.text('Atla'));
      await pumpFor(tester, const Duration(seconds: 1));
    }

    // 2) Giriş (oturum yoksa)
    final emailField = find.widgetWithText(TextField, 'Okul e-postası');
    if (emailField.evaluate().isNotEmpty) {
      await tester.enterText(emailField, 'ayse@ogr.iuc.edu.tr');
      await tester.enterText(find.widgetWithText(TextField, 'Şifre'), 'bulgetir123');
      await tester.tap(find.text('Giriş yap').last);
    }

    // 3) Kayıp listesi emülatördeki örnek ilanlarla dolar (Firestore → SQLite)
    await pumpUntil(tester, find.text('Kulaklık'), timeout: const Duration(seconds: 30));
    expect(find.text('Şemsiye'), findsOneWidget);

    // 4) Türkçe karakter bağımsız arama: "kulak" yalnızca Kulaklık'ı bulur
    await tester.enterText(find.widgetWithText(TextField, 'Kayıp ilanlarda ara'), 'kulak');
    await pumpFor(tester, const Duration(milliseconds: 800));
    expect(find.text('Kulaklık'), findsOneWidget);
    expect(find.text('Şemsiye'), findsNothing);

    // 5) Detay ekranında akıllı eşleştirme "Beyaz kulaklık kutusu"nu önerir
    await tester.tap(find.text('Kulaklık'));
    await pumpUntil(tester, find.text('Kütüphane 2. kat'));
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -900));
    await pumpUntil(tester, find.text('Beyaz kulaklık kutusu'));
    await tester.tap(find.byTooltip('Geri').first);
    await pumpFor(tester, const Duration(seconds: 1));

    // 6) Bulundu sekmesi
    await tester.tap(find.text('Bulundu').last);
    await pumpUntil(tester, find.text('Öğrenci kartı'));

    // 7) Yeni Bulundu ilanı yayınla
    final title = 'Test matarası ${DateTime.now().millisecondsSinceEpoch % 100000}';
    await tester.tap(find.byTooltip('Bulunan eşya ilanı ver'));
    await pumpUntil(tester, find.widgetWithText(TextField, 'Başlık'));
    await tester.enterText(find.widgetWithText(TextField, 'Başlık'), title);
    // Kategori ızgarası alt eylem çubuğunun altında kalmasın diye ortaya kaydırılır.
    final other = find.descendant(of: find.byType(ItemFormScreen), matching: find.text('Diğer'));
    await tester.ensureVisible(other);
    await tester.drag(find.descendant(of: find.byType(ItemFormScreen), matching: find.byType(Scrollable)).first,
        const Offset(0, -250));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(other);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Yayınla'));
    await pumpUntil(tester, find.text('İlan yayınlandı'));
    expect(find.text(title), findsWidgets);

    // 8) Eşitleme: ilan birkaç saniye içinde sunucuda (emülatör) görünür
    QuerySnapshot<Map<String, dynamic>>? snap;
    final end = DateTime.now().add(const Duration(seconds: 20));
    while (DateTime.now().isBefore(end)) {
      snap = await FirebaseFirestore.instance.collection('items').where('title', isEqualTo: title).get();
      if (snap.docs.isNotEmpty) break;
      await pumpFor(tester, const Duration(milliseconds: 500));
    }
    expect(snap?.docs, isNotEmpty, reason: 'İlan Firestore\'a eşitlenmedi');
    final data = snap!.docs.first.data();
    expect(data['type'], 'found');
    expect(data['category'], 'other');
    expect(data['deleted'], isFalse);
  });
}
