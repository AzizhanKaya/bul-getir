import 'package:bul_getir/core/theme/app_theme.dart';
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
    testWidgets('etiket adı, başlık ve QR kodu çizilir (${mode.name})', (tester) async {
      await tester.pumpWidget(
        _host(
          const TagSticker(tagId: 'abc234defg56', label: 'Siyah sırt çantası'),
          mode: mode,
        ),
      );

      expect(find.text('Siyah sırt çantası'), findsOneWidget);
      expect(find.text('Bu eşyayı bulduysan okut'), findsOneWidget);
      expect(find.text('Bul-Getir'), findsOneWidget);
      expect(find.textContaining('Kamera ile okut veya Bul-Getir'), findsOneWidget);
      expect(find.byIcon(Icons.arrow_forward_rounded), findsOneWidget);

      final code = tester.widget<TagQrCode>(find.byType(TagQrCode));
      expect(code.tagId, 'abc234defg56');
      final qr = tester.widget<QrImageView>(find.byType(QrImageView));
      expect(qr.errorCorrectionLevel, QrErrorCorrectLevel.Q);
      expect(qr.backgroundColor, Colors.white);

      // Koyu temada da etiket beyaz zeminli kalır (okunabilirlik ve baskı için).
      final sticker = tester.widget<Container>(
        find.descendant(of: find.byType(TagSticker), matching: find.byType(Container)).first,
      );
      expect((sticker.decoration! as BoxDecoration).color, Colors.white);
      expect(tester.getSize(find.byType(TagSticker)).width, TagSticker.width);
    });
  }

  testWidgets('uzun ad taşmadan iki satırda kesilir', (tester) async {
    await tester.pumpWidget(
      _host(const TagSticker(tagId: 'abc234defg56', label: 'Gri laptop çantası, içinde şarj aleti ve not defteri var')),
    );
    expect(tester.takeException(), isNull);
    final text = tester.widget<Text>(find.textContaining('Gri laptop'));
    expect(text.maxLines, 2);
  });
}
