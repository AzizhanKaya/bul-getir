import 'package:material_ui/material_ui.dart';

import '../../data/models/item.dart';

/// Sunumdaki renk dili: lacivert zemin, Kayıp için turuncu, Bulundu için mavi.
class AppColors {
  AppColors._();

  static const Color navy = Color(0xFF1B2A3D);
  static const Color navyDeep = Color(0xFF111C2A);
  static const Color navySoft = Color(0xFF2A3B52);

  static const Color lost = Color(0xFFD9772B);
  static const Color lostSoft = Color(0xFFFBEBDD);
  static const Color lostSoftDark = Color(0xFF3A2A1E);

  static const Color found = Color(0xFF2D7DD2);
  static const Color foundSoft = Color(0xFFE1EDFA);
  static const Color foundSoftDark = Color(0xFF1C2C40);

  static const Color resolved = Color(0xFF2E9E6A);
  static const Color resolvedSoft = Color(0xFFE0F3EA);
  static const Color resolvedSoftDark = Color(0xFF1A3328);

  static const Color danger = Color(0xFFD64545);

  static const Color paper = Color(0xFFF6F5F2);
  static const Color line = Color(0xFFE6E2DA);
  static const Color ink = Color(0xFF1B2A3D);
  static const Color inkMuted = Color(0xFF5E6B7C);

  static const Color darkBg = Color(0xFF0E1621);
  static const Color darkSurface = Color(0xFF162131);
  static const Color darkSurfaceHigh = Color(0xFF1E2B3E);
  static const Color darkLine = Color(0xFF2A384C);
  static const Color darkInk = Color(0xFFEDEFF3);
  static const Color darkInkMuted = Color(0xFF9AA6B6);

  /// İlan türüne göre vurgu rengi.
  static Color forType(ItemType type) =>
      type == ItemType.lost ? lost : found;

  /// İlan türüne göre yumuşak (zemin) renk.
  static Color softForType(ItemType type, Brightness b) {
    final dark = b == Brightness.dark;
    if (type == ItemType.lost) return dark ? lostSoftDark : lostSoft;
    return dark ? foundSoftDark : foundSoft;
  }
}

/// Boşluk ve köşe yarıçapı ölçeği (4'ün katları).
class Gap {
  Gap._();
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;

  static const double radiusSm = 10;
  static const double radius = 14;
  static const double radiusLg = 20;
}

class AppTheme {
  AppTheme._();

  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final bg = dark ? AppColors.darkBg : AppColors.paper;
    final surface = dark ? AppColors.darkSurface : Colors.white;
    final surfaceHigh = dark ? AppColors.darkSurfaceHigh : const Color(0xFFEFEDE8);
    final ink = dark ? AppColors.darkInk : AppColors.ink;
    final muted = dark ? AppColors.darkInkMuted : AppColors.inkMuted;
    final line = dark ? AppColors.darkLine : AppColors.line;

    final scheme = ColorScheme(
      brightness: brightness,
      primary: dark ? const Color(0xFF8FB4E8) : AppColors.navy,
      onPrimary: dark ? AppColors.navyDeep : Colors.white,
      primaryContainer: dark ? AppColors.navySoft : const Color(0xFFDDE5F0),
      onPrimaryContainer: dark ? AppColors.darkInk : AppColors.navy,
      secondary: AppColors.lost,
      onSecondary: Colors.white,
      secondaryContainer: dark ? AppColors.lostSoftDark : AppColors.lostSoft,
      onSecondaryContainer: dark ? const Color(0xFFF5C9A3) : const Color(0xFF7A3E10),
      tertiary: AppColors.found,
      onTertiary: Colors.white,
      tertiaryContainer: dark ? AppColors.foundSoftDark : AppColors.foundSoft,
      onTertiaryContainer: dark ? const Color(0xFFB5D3F5) : const Color(0xFF123F70),
      error: AppColors.danger,
      onError: Colors.white,
      surface: surface,
      onSurface: ink,
      onSurfaceVariant: muted,
      surfaceContainerLowest: dark ? AppColors.darkBg : Colors.white,
      surfaceContainerLow: dark ? const Color(0xFF131D2B) : const Color(0xFFFAF9F6),
      surfaceContainer: dark ? AppColors.darkSurface : const Color(0xFFF3F1EC),
      surfaceContainerHigh: surfaceHigh,
      surfaceContainerHighest: dark ? const Color(0xFF26354A) : const Color(0xFFE8E5DF),
      outline: dark ? const Color(0xFF3A4A60) : const Color(0xFFCFCAC0),
      outlineVariant: line,
      shadow: Colors.black,
      scrim: Colors.black,
      inverseSurface: dark ? AppColors.darkInk : AppColors.navy,
      onInverseSurface: dark ? AppColors.navy : Colors.white,
      inversePrimary: dark ? AppColors.navy : const Color(0xFF8FB4E8),
    );

    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: bg,
      visualDensity: VisualDensity.standard,
    );

    final text = base.textTheme.apply(bodyColor: ink, displayColor: ink).copyWith(
          headlineMedium: base.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w800, letterSpacing: -0.5, color: ink),
          headlineSmall: base.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800, letterSpacing: -0.3, color: ink),
          titleLarge: base.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700, letterSpacing: -0.2, color: ink),
          titleMedium: base.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600, color: ink),
          titleSmall: base.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600, color: ink),
          bodyMedium: base.textTheme.bodyMedium?.copyWith(color: ink, height: 1.35),
          bodySmall: base.textTheme.bodySmall?.copyWith(color: muted, height: 1.3),
          labelLarge: base.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
          labelSmall: base.textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w600, letterSpacing: 0.2, color: muted),
        );

    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(Gap.radius));

    return base.copyWith(
      textTheme: text,
      appBarTheme: AppBarTheme(
        backgroundColor: bg,
        foregroundColor: ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        centerTitle: false,
        titleTextStyle: text.titleLarge?.copyWith(fontSize: 22, fontWeight: FontWeight.w800),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Gap.radius),
          side: BorderSide(color: line),
        ),
      ),
      dividerTheme: DividerThemeData(color: line, thickness: 1, space: 1),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: dark ? AppColors.navySoft : const Color(0xFFE4E9F1),
        elevation: 0,
        height: 68,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return text.labelMedium?.copyWith(
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? ink : muted,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(color: selected ? ink : muted, size: 24);
        }),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: Gap.lg, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Gap.radiusSm),
          borderSide: BorderSide(color: line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Gap.radiusSm),
          borderSide: BorderSide(color: line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Gap.radiusSm),
          borderSide: BorderSide(color: scheme.primary, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Gap.radiusSm),
          borderSide: const BorderSide(color: AppColors.danger),
        ),
        hintStyle: TextStyle(color: muted),
        labelStyle: TextStyle(color: muted),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 50),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Gap.radiusSm)),
          textStyle: text.labelLarge?.copyWith(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 50),
          foregroundColor: ink,
          side: BorderSide(color: line),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Gap.radiusSm)),
          textStyle: text.labelLarge?.copyWith(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: scheme.primary,
          textStyle: text.labelLarge?.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surface,
        selectedColor: dark ? AppColors.navySoft : AppColors.navy,
        secondarySelectedColor: dark ? AppColors.navySoft : AppColors.navy,
        labelStyle: text.labelLarge?.copyWith(color: ink),
        secondaryLabelStyle: text.labelLarge?.copyWith(color: Colors.white),
        side: BorderSide(color: line),
        shape: StadiumBorder(side: BorderSide(color: line)),
        showCheckmark: false,
        padding: const EdgeInsets.symmetric(horizontal: Gap.sm, vertical: 6),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: muted,
        contentPadding: const EdgeInsets.symmetric(horizontal: Gap.lg),
        titleTextStyle: text.titleSmall,
        subtitleTextStyle: text.bodySmall,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(Gap.radiusLg)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shape: shape,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: dark ? AppColors.darkSurfaceHigh : AppColors.navy,
        contentTextStyle: text.bodyMedium?.copyWith(color: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Gap.radiusSm)),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Gap.radiusLg)),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          selectedBackgroundColor: dark ? AppColors.navySoft : AppColors.navy,
          selectedForegroundColor: Colors.white,
          side: BorderSide(color: line),
        ),
      ),
    );
  }
}
