import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoTextThemeData, CupertinoThemeData, NoDefaultCupertinoThemeData;
import 'package:material_ui/material_ui.dart';

import '../../data/models/item.dart';

// Görsel kimlik: "kategorinin standardı, kusursuz işçilikle".
// iPhone'un kendi uygulamalarının (Bul, Hatırlatıcılar, Cüzdan) yanında yerli
// duran bir iOS uygulaması: sistem zeminleri, gruplu listeler, SF yazı ailesi
// ve TEK vurgu rengi. Kayıp / Bulundu / Teslim / Eşleşme yalnızca etiket ve
// ikonlarda anlam rengi taşır; dekorasyon için renk kullanılmaz.

/// Açık/koyu görünüme göre çözülen renk paleti. Ekranlar renkleri
/// `AppPalette.of(context)` ile alır; ham hex kullanmaz.
@immutable
class AppPalette {
  const AppPalette({
    required this.brightness,
    required this.groupedBackground,
    required this.background,
    required this.cell,
    required this.cellElevated,
    required this.label,
    required this.secondaryLabel,
    required this.tertiaryLabel,
    required this.placeholder,
    required this.separator,
    required this.fill,
    required this.secondaryFill,
    required this.tertiaryFill,
    required this.tint,
    required this.tintPressed,
    required this.tintSoft,
    required this.onTint,
    required this.lost,
    required this.lostSoft,
    required this.found,
    required this.foundSoft,
    required this.resolved,
    required this.resolvedSoft,
    required this.match,
    required this.matchSoft,
    required this.danger,
    required this.dangerSoft,
    required this.toggleOn,
  });

  final Brightness brightness;

  /// Gruplu ekranların zemini (Ayarlar, Profil, formlar).
  final Color groupedBackground;

  /// Düz liste ekranlarının zemini (Kayıp, Bulundu, sohbet).
  final Color background;

  /// Gruplu hücre zemini.
  final Color cell;

  /// Sayfa, açılır menü gibi yükseltilmiş yüzeyler.
  final Color cellElevated;

  final Color label;
  final Color secondaryLabel;
  final Color tertiaryLabel;
  final Color placeholder;
  final Color separator;

  /// iOS sistem dolguları: arama alanı, gri düğme, çip zemini.
  final Color fill;
  final Color secondaryFill;
  final Color tertiaryFill;

  /// Tek vurgu rengi: tüm etkileşimli öğeler.
  final Color tint;
  final Color tintPressed;
  final Color tintSoft;
  final Color onTint;

  final Color lost;
  final Color lostSoft;
  final Color found;
  final Color foundSoft;
  final Color resolved;
  final Color resolvedSoft;

  /// Yalnızca eşleşme anına ayrılmış çivit.
  final Color match;
  final Color matchSoft;

  final Color danger;
  final Color dangerSoft;
  final Color toggleOn;

  bool get isDark => brightness == Brightness.dark;

  static const AppPalette light = AppPalette(
    brightness: Brightness.light,
    groupedBackground: Color(0xFFF2F2F7),
    background: Color(0xFFFFFFFF),
    cell: Color(0xFFFFFFFF),
    cellElevated: Color(0xFFFFFFFF),
    label: Color(0xFF000000),
    secondaryLabel: Color(0xFF6B6B70),
    tertiaryLabel: Color(0xFF9C9CA1),
    placeholder: Color(0xFF737378),
    separator: Color(0xFFC6C6C8),
    fill: Color(0x33787880),
    secondaryFill: Color(0x29787880),
    tertiaryFill: Color(0x1F767680),
    tint: Color(0xFF2563EB),
    tintPressed: Color(0xFF1D4FC4),
    tintSoft: Color(0xFFE8EFFD),
    onTint: Color(0xFFFFFFFF),
    lost: Color(0xFFC2410C),
    lostSoft: Color(0xFFFFF0E5),
    found: Color(0xFF0E7490),
    foundSoft: Color(0xFFE2F5F9),
    resolved: Color(0xFF15803D),
    resolvedSoft: Color(0xFFE6F5EB),
    match: Color(0xFF4F46E5),
    matchSoft: Color(0xFFEEEFFE),
    danger: Color(0xFFDC2626),
    dangerSoft: Color(0xFFFDECEC),
    toggleOn: Color(0xFF34C759),
  );

  static const AppPalette dark = AppPalette(
    brightness: Brightness.dark,
    groupedBackground: Color(0xFF000000),
    background: Color(0xFF000000),
    cell: Color(0xFF1C1C1E),
    cellElevated: Color(0xFF2C2C2E),
    label: Color(0xFFFFFFFF),
    secondaryLabel: Color(0xFFA1A1A8),
    tertiaryLabel: Color(0xFF6E6E74),
    placeholder: Color(0xFF8E8E94),
    separator: Color(0xFF38383A),
    fill: Color(0x5C787880),
    secondaryFill: Color(0x52787880),
    tertiaryFill: Color(0x3D767680),
    tint: Color(0xFF4A8CFF),
    tintPressed: Color(0xFF6FA3FF),
    tintSoft: Color(0xFF14264A),
    onTint: Color(0xFFFFFFFF),
    lost: Color(0xFFFF9F0A),
    lostSoft: Color(0xFF3A2510),
    found: Color(0xFF5AC8E0),
    foundSoft: Color(0xFF0F2E36),
    resolved: Color(0xFF30D158),
    resolvedSoft: Color(0xFF10301B),
    match: Color(0xFF8E8BFF),
    matchSoft: Color(0xFF221F4D),
    danger: Color(0xFFFF453A),
    dangerSoft: Color(0xFF3D1513),
    toggleOn: Color(0xFF30D158),
  );

  static AppPalette of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;

  Color forType(ItemType type) => type == ItemType.lost ? lost : found;
  Color softForType(ItemType type) => type == ItemType.lost ? lostSoft : foundSoft;
}

/// Geriye dönük uyumluluk için marka sabitleri (açık görünüm değerleri).
/// Yeni kod `AppPalette.of(context)` kullanmalı.
class AppColors {
  AppColors._();

  static const Color tint = Color(0xFF2563EB);
  static const Color ink = Color(0xFF000000);
  static const Color lost = Color(0xFFC2410C);
  static const Color found = Color(0xFF0E7490);
  static const Color resolved = Color(0xFF15803D);
  static const Color match = Color(0xFF4F46E5);
  static const Color danger = Color(0xFFDC2626);

  // --- Geçiş dönemi takma adları: eski görsel kimlikten kalan adlar. Yeni
  // kodda kullanmayın; ekranlar AppPalette'e taşınınca silinecek.
  @Deprecated('AppPalette.of(context).tint kullanın')
  static const Color navy = tint;
  @Deprecated('AppPalette kullanın')
  static const Color navyDeep = Color(0xFF000000);
  @Deprecated('AppPalette kullanın')
  static const Color navySoft = Color(0xFF14264A);
  @Deprecated('AppPalette kullanın')
  static const Color lostSoft = Color(0xFFFFF0E5);
  @Deprecated('AppPalette kullanın')
  static const Color lostSoftDark = Color(0xFF3A2510);
  @Deprecated('AppPalette kullanın')
  static const Color foundSoft = Color(0xFFE2F5F9);
  @Deprecated('AppPalette kullanın')
  static const Color foundSoftDark = Color(0xFF0F2E36);
  @Deprecated('AppPalette kullanın')
  static const Color resolvedSoft = Color(0xFFE6F5EB);
  @Deprecated('AppPalette kullanın')
  static const Color resolvedSoftDark = Color(0xFF10301B);
  @Deprecated('AppPalette kullanın')
  static const Color inkMuted = Color(0xFF6B6B70);
  @Deprecated('AppPalette kullanın')
  static const Color darkBg = Color(0xFF000000);
  @Deprecated('AppPalette kullanın')
  static const Color darkSurfaceHigh = Color(0xFF2C2C2E);
  @Deprecated('AppPalette kullanın')
  static const Color darkInk = Color(0xFFFFFFFF);
  @Deprecated('AppPalette kullanın')
  static const Color darkInkMuted = Color(0xFFA1A1A8);

  static Color forType(ItemType type) => type == ItemType.lost ? lost : found;

  static Color softForType(ItemType type, Brightness b) {
    final p = b == Brightness.dark ? AppPalette.dark : AppPalette.light;
    return p.softForType(type);
  }
}

/// iOS düzen ölçüsü (pt). Kenar boşluğu 16, gruplu hücre köşesi 10.
class Gap {
  Gap._();
  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 32;

  /// Ekran kenar boşluğu.
  static const double page = 16;

  static const double radiusSm = 8;

  /// Gruplu liste ve hücre köşesi.
  static const double radius = 10;

  /// Düğme ve sayfa köşesi.
  static const double radiusLg = 14;

  /// Liste küçük resmi.
  static const double thumb = 80;

  /// Dokunma hedefi alt sınırı.
  static const double minTap = 44;
}

/// iOS metin stilleri (Dynamic Type adlarıyla). Yazı ailesi sistemden (SF Pro).
class AppText {
  AppText._();

  static const TextStyle largeTitle = TextStyle(fontSize: 34, height: 41 / 34, fontWeight: FontWeight.w700, letterSpacing: 0.37);
  static const TextStyle title1 = TextStyle(fontSize: 28, height: 34 / 28, fontWeight: FontWeight.w700, letterSpacing: 0.36);
  static const TextStyle title2 = TextStyle(fontSize: 22, height: 28 / 22, fontWeight: FontWeight.w700, letterSpacing: 0.35);
  static const TextStyle title3 = TextStyle(fontSize: 20, height: 25 / 20, fontWeight: FontWeight.w600, letterSpacing: 0.38);
  static const TextStyle headline = TextStyle(fontSize: 17, height: 22 / 17, fontWeight: FontWeight.w600, letterSpacing: -0.43);
  static const TextStyle body = TextStyle(fontSize: 17, height: 22 / 17, fontWeight: FontWeight.w400, letterSpacing: -0.43);
  static const TextStyle callout = TextStyle(fontSize: 16, height: 21 / 16, fontWeight: FontWeight.w400, letterSpacing: -0.31);
  static const TextStyle subheadline = TextStyle(fontSize: 15, height: 20 / 15, fontWeight: FontWeight.w400, letterSpacing: -0.23);
  static const TextStyle footnote = TextStyle(fontSize: 13, height: 18 / 13, fontWeight: FontWeight.w400, letterSpacing: -0.08);
  static const TextStyle caption1 = TextStyle(fontSize: 12, height: 16 / 12, fontWeight: FontWeight.w400, letterSpacing: 0);
  static const TextStyle caption2 = TextStyle(fontSize: 11, height: 13 / 11, fontWeight: FontWeight.w400, letterSpacing: 0.06);
}

class AppTheme {
  AppTheme._();

  static ThemeData light() => _build(AppPalette.light);
  static ThemeData dark() => _build(AppPalette.dark);

  static ThemeData _build(AppPalette p) {
    final scheme = ColorScheme(
      brightness: p.brightness,
      primary: p.tint,
      onPrimary: p.onTint,
      primaryContainer: p.tintSoft,
      onPrimaryContainer: p.tint,
      secondary: p.match,
      onSecondary: Colors.white,
      secondaryContainer: p.matchSoft,
      onSecondaryContainer: p.match,
      tertiary: p.found,
      onTertiary: Colors.white,
      tertiaryContainer: p.foundSoft,
      onTertiaryContainer: p.found,
      error: p.danger,
      onError: Colors.white,
      errorContainer: p.dangerSoft,
      onErrorContainer: p.danger,
      surface: p.cell,
      onSurface: p.label,
      onSurfaceVariant: p.secondaryLabel,
      surfaceContainerLowest: p.background,
      surfaceContainerLow: p.cell,
      surfaceContainer: p.cell,
      surfaceContainerHigh: p.cellElevated,
      surfaceContainerHighest: p.isDark ? const Color(0xFF3A3A3C) : const Color(0xFFE5E5EA),
      outline: p.separator,
      outlineVariant: p.separator,
      shadow: Colors.black,
      scrim: Colors.black,
      inverseSurface: p.isDark ? const Color(0xFFF2F2F7) : const Color(0xFF1C1C1E),
      onInverseSurface: p.isDark ? Colors.black : Colors.white,
      inversePrimary: p.isDark ? AppPalette.light.tint : AppPalette.dark.tint,
    );

    final base = ThemeData(
      useMaterial3: true,
      brightness: p.brightness,
      colorScheme: scheme,
      platform: TargetPlatform.iOS,
      scaffoldBackgroundColor: p.groupedBackground,
      canvasColor: p.groupedBackground,
      splashFactory: NoSplash.splashFactory,
      splashColor: Colors.transparent,
      highlightColor: p.fill,
      hoverColor: Colors.transparent,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      visualDensity: VisualDensity.standard,
    );

    TextStyle c(TextStyle s, [Color? color]) => s.copyWith(color: color ?? p.label);

    final text = base.textTheme.copyWith(
      displayLarge: c(AppText.largeTitle),
      displayMedium: c(AppText.largeTitle),
      displaySmall: c(AppText.title1),
      headlineLarge: c(AppText.largeTitle),
      headlineMedium: c(AppText.title1),
      headlineSmall: c(AppText.title2),
      titleLarge: c(AppText.title3),
      titleMedium: c(AppText.headline),
      titleSmall: c(AppText.subheadline.copyWith(fontWeight: FontWeight.w600)),
      bodyLarge: c(AppText.body),
      bodyMedium: c(AppText.subheadline),
      bodySmall: c(AppText.footnote, p.secondaryLabel),
      labelLarge: c(AppText.headline),
      labelMedium: c(AppText.caption1, p.secondaryLabel),
      labelSmall: c(AppText.caption2, p.secondaryLabel),
    );

    final buttonShape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(Gap.radiusLg));

    return base.copyWith(
      textTheme: text,
      primaryTextTheme: text,
      iconTheme: IconThemeData(color: p.tint, size: 22),
      cupertinoOverrideTheme: NoDefaultCupertinoThemeData(
        brightness: p.brightness,
        primaryColor: p.tint,
        primaryContrastingColor: p.onTint,
        barBackgroundColor: p.isDark ? const Color(0xF01D1D1D) : const Color(0xF0F9F9F9),
        scaffoldBackgroundColor: p.groupedBackground,
        textTheme: CupertinoTextThemeData(primaryColor: p.tint),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: p.groupedBackground,
        foregroundColor: p.tint,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        iconTheme: IconThemeData(color: p.tint, size: 22),
        actionsIconTheme: IconThemeData(color: p.tint, size: 22),
        titleTextStyle: c(AppText.headline),
        toolbarHeight: 44,
      ),
      cardTheme: CardThemeData(
        color: p.cell,
        elevation: 0,
        margin: EdgeInsets.zero,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Gap.radius)),
      ),
      dividerTheme: DividerThemeData(color: p.separator, thickness: 0.5, space: 0.5),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.cell,
        isDense: false,
        contentPadding: const EdgeInsets.symmetric(horizontal: Gap.lg, vertical: 13),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Gap.radius),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Gap.radius),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Gap.radius),
          borderSide: BorderSide(color: p.tint, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Gap.radius),
          borderSide: BorderSide(color: p.danger, width: 1),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Gap.radius),
          borderSide: BorderSide(color: p.danger, width: 1.5),
        ),
        hintStyle: AppText.body.copyWith(color: p.placeholder),
        labelStyle: AppText.body.copyWith(color: p.placeholder),
        floatingLabelStyle: AppText.footnote.copyWith(color: p.secondaryLabel),
        helperStyle: AppText.footnote.copyWith(color: p.secondaryLabel),
        errorStyle: AppText.footnote.copyWith(color: p.danger),
        counterStyle: AppText.caption1.copyWith(color: p.secondaryLabel),
        prefixIconColor: p.secondaryLabel,
        suffixIconColor: p.secondaryLabel,
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: p.tint,
        selectionColor: p.tint.withValues(alpha: 0.25),
        selectionHandleColor: p.tint,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: p.tint,
          foregroundColor: p.onTint,
          disabledBackgroundColor: p.fill,
          disabledForegroundColor: p.tertiaryLabel,
          minimumSize: const Size(64, 50),
          elevation: 0,
          shape: buttonShape,
          textStyle: AppText.headline,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        // iOS "gri" düğme: dolgu zeminde vurgu rengi metin, kenarlık yok.
        style: OutlinedButton.styleFrom(
          backgroundColor: p.tertiaryFill,
          foregroundColor: p.tint,
          minimumSize: const Size(64, 50),
          side: BorderSide.none,
          shape: buttonShape,
          textStyle: AppText.headline,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: p.tint,
          minimumSize: const Size(44, 44),
          textStyle: AppText.body,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: p.tint,
          minimumSize: const Size(44, 44),
          highlightColor: p.fill,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: p.tertiaryFill,
        selectedColor: p.tint,
        disabledColor: p.tertiaryFill,
        labelStyle: AppText.subheadline.copyWith(color: p.label, fontWeight: FontWeight.w500),
        secondaryLabelStyle: AppText.subheadline.copyWith(color: p.onTint, fontWeight: FontWeight.w600),
        side: BorderSide.none,
        shape: const StadiumBorder(),
        showCheckmark: false,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        labelPadding: const EdgeInsets.symmetric(horizontal: 8),
      ),
      listTileTheme: ListTileThemeData(
        tileColor: p.cell,
        iconColor: p.tint,
        textColor: p.label,
        minVerticalPadding: 10,
        contentPadding: const EdgeInsets.symmetric(horizontal: Gap.lg),
        titleTextStyle: c(AppText.body),
        subtitleTextStyle: AppText.subheadline.copyWith(color: p.secondaryLabel),
      ),
      switchTheme: SwitchThemeData(
        trackColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? p.toggleOn : p.fill),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: p.tint, linearTrackColor: p.fill),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.groupedBackground,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: p.tertiaryLabel,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(Gap.radiusLg)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.cellElevated,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Gap.radiusLg)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: p.isDark ? const Color(0xFF2C2C2E) : const Color(0xF21C1C1E),
        contentTextStyle: AppText.subheadline.copyWith(color: Colors.white),
        actionTextColor: p.isDark ? p.tint : const Color(0xFF7FB0FF),
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Gap.radiusLg)),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: p.tint,
        foregroundColor: p.onTint,
        elevation: 2,
        shape: const CircleBorder(),
      ),
      badgeTheme: BadgeThemeData(
        backgroundColor: const Color(0xFFFF3B30),
        textColor: Colors.white,
        textStyle: AppText.caption2.copyWith(fontWeight: FontWeight.w600, color: Colors.white),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: p.isDark ? const Color(0xFF3A3A3C) : const Color(0xE61C1C1E),
          borderRadius: BorderRadius.circular(Gap.radiusSm),
        ),
        textStyle: AppText.footnote.copyWith(color: Colors.white),
      ),
    );
  }

  /// Gerekirse doğrudan Cupertino teması.
  static CupertinoThemeData cupertino(Brightness b) {
    final p = b == Brightness.dark ? AppPalette.dark : AppPalette.light;
    return CupertinoThemeData(brightness: b, primaryColor: p.tint, scaffoldBackgroundColor: p.groupedBackground);
  }
}
