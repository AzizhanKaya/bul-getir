import 'package:bul_getir/core/theme/app_theme.dart';
import 'package:bul_getir/core/widgets/app_icons.dart';
import 'package:bul_getir/features/tags/widgets/tag_qr.dart';
import 'package:bul_getir/features/tags/widgets/tag_sticker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

Widget _host(Widget child, {ThemeMode mode = ThemeMode.light}) => MaterialApp(
  theme: AppTheme.light(),
  darkTheme: AppTheme.dark(),
  themeMode: mode,
  home: Scaffold(body: Center(child: child)),
);

void main() {
  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('Cüzdan kartı: şerit, ad, not ve QR kodu (${mode.name})', (tester) async {
      await tester.pumpWidget(
        _host(
          const TagSticker(
            tagId: 'abc234defg56',
            label: 'Siyah sırt çantası',
            note: 'Bulursanız lütfen uygulamadan yazın.',
          ),
          mode: mode,
        ),
      );

      expect(find.text('Bul-Getir'), findsOneWidget);
      expect(find.text('QR etiket'), findsOneWidget);
      expect(find.text('Siyah sırt çantası'), findsOneWidget);
      expect(find.text('Bulursanız lütfen uygulamadan yazın.'), findsOneWidget);
      expect(find.textContaining('Kamera ile okutun veya Bul-Getir', findRichText: true), findsOneWidget);
      expect(find.byIcon(AppIcons.forward), findsOneWidget);

      final code = tester.widget<TagQrCode>(find.byType(TagQrCode));
      expect(code.tagId, 'abc234defg56');
      final qr = tester.widget<QrImageView>(find.byType(QrImageView));
      expect(qr.errorCorrectionLevel, QrErrorCorrectLevel.Q);
      expect(qr.backgroundColor, Colors.white);
      expect(qr.dataModuleStyle.color, Colors.black);

      // Koyu temada da kart beyaz gövdeli ve aynı vurgu şeritli kalır
      // (okunabilirlik ve dışa aktarılan PNG aynı görünsün diye).
      final card = tester.widget<Container>(
        find.descendant(of: find.byType(TagSticker), matching: find.byType(Container)).first,
      );
      final deco = card.decoration! as BoxDecoration;
      expect(deco.color, Colors.white);
      expect(deco.borderRadius, BorderRadius.circular(Gap.radiusLg));
      final strip = tester.widget<Container>(
        find.ancestor(of: find.text('Bul-Getir'), matching: find.byType(Container)).first,
      );
      expect(strip.color, AppPalette.light.tint);
      final label = tester.widget<Text>(find.text('Siyah sırt çantası'));
      expect(label.style?.color, AppPalette.light.label);
      expect(tester.getSize(find.byType(TagSticker)).width, TagSticker.width);
    });
  }

  testWidgets('not yoksa gösterilmez', (tester) async {
    await tester.pumpWidget(_host(const TagSticker(tagId: 'abc234defg56', label: 'Ev anahtarı')));
    final texts = tester.widgetList<Text>(find.descendant(of: find.byType(TagSticker), matching: find.byType(Text)));
    // Şerit (2), ad (1) ve okutma açıklaması (1).
    expect(texts.length, 4);
  });

  testWidgets('uzun ad taşmadan iki satırda kesilir', (tester) async {
    await tester.pumpWidget(
      _host(const TagSticker(tagId: 'abc234defg56', label: 'Gri laptop çantası, içinde şarj aleti ve not defteri var')),
    );
    expect(tester.takeException(), isNull);
    final text = tester.widget<Text>(find.textContaining('Gri laptop'));
    expect(text.maxLines, 2);
  });
}
