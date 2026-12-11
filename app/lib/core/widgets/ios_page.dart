import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoNavigationBar, CupertinoSliverNavigationBar, CupertinoSliverRefreshControl;
import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Üst düzey ekranlar için iOS büyük başlıklı sayfa (Kayıp, Bulundu, Profil,
/// Mesajlar…). Başlık kaydırınca satır içine küçülür; sağdaki eylemler
/// gezinme çubuğunda durur. İçerik [slivers] olarak verilir.
class LargeTitlePage extends StatelessWidget {
  const LargeTitlePage({
    super.key,
    required this.title,
    required this.slivers,
    this.trailing = const [],
    this.leading,
    this.onRefresh,
    this.grouped = true,
    this.controller,
    this.bottom,
  });

  final String title;
  final List<Widget> slivers;

  /// Gezinme çubuğunun sağındaki düğmeler (en çok üç).
  final List<Widget> trailing;
  final Widget? leading;

  /// Aşağı çekip yenileme (iOS yenileme göstergesi).
  final Future<void> Function()? onRefresh;

  /// `true`: gruplu gri zemin; `false`: düz liste beyaz/siyah zemini.
  final bool grouped;
  final ScrollController? controller;

  /// Sayfanın altına sabitlenen alan (ör. eylem çubuğu).
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final bg = grouped ? p.groupedBackground : p.background;
    return Scaffold(
      backgroundColor: bg,
      bottomNavigationBar: bottom,
      body: CustomScrollView(
        controller: controller,
        physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
        slivers: [
          CupertinoSliverNavigationBar(
            largeTitle: Text(title),
            leading: leading,
            backgroundColor: bg.withValues(alpha: 0.94),
            // Büyük başlık açıkken alt çizgi olmaz (iOS); içerik kendi ayırıcısını taşır.
            border: null,
            stretch: true,
            trailing: trailing.isEmpty
                ? null
                : Row(mainAxisSize: MainAxisSize.min, children: trailing),
          ),
          if (onRefresh != null) CupertinoSliverRefreshControl(onRefresh: onRefresh),
          ...slivers,
        ],
      ),
    );
  }
}

/// Alt ekranlar için satır içi başlıklı iOS sayfası. Geri düğmesi otomatik.
class InlinePage extends StatelessWidget {
  const InlinePage({
    super.key,
    required this.title,
    required this.body,
    this.trailing,
    this.leading,
    this.grouped = true,
    this.bottom,
    this.titleWidget,
  });

  final String title;
  final Widget body;
  final Widget? trailing;
  final Widget? leading;
  final bool grouped;
  final Widget? bottom;

  /// Başlık yerine özel içerik (ör. avatar + ad).
  final Widget? titleWidget;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final bg = grouped ? p.groupedBackground : p.background;
    return Scaffold(
      backgroundColor: bg,
      appBar: CupertinoNavigationBar(
        middle: titleWidget ?? Text(title),
        trailing: trailing,
        leading: leading,
        backgroundColor: bg.withValues(alpha: 0.94),
        border: Border(bottom: BorderSide(color: p.separator, width: 0.0)),
      ),
      body: body,
      bottomNavigationBar: bottom,
    );
  }
}

/// Gezinme çubuğu için 44 pt'lik ikon düğmesi (rozet destekli).
class NavIconButton extends StatelessWidget {
  const NavIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.badge = 0,
    this.color,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final int badge;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return SizedBox.square(
      dimension: 44,
      child: IconButton(
        tooltip: badge > 0 ? '$tooltip, $badge okunmamış' : tooltip,
        onPressed: onPressed,
        padding: EdgeInsets.zero,
        icon: Badge(
          isLabelVisible: badge > 0,
          label: Text(badge > 99 ? '99+' : '$badge'),
          child: Icon(icon, size: 24, color: color ?? p.tint),
        ),
      ),
    );
  }
}

/// Altta sabit eylem çubuğu (form gönder, mesaj gönder…). Güvenli alanı korur.
class BottomActionBar extends StatelessWidget {
  const BottomActionBar({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.groupedBackground.withValues(alpha: 0.96),
        border: Border(top: BorderSide(color: p.separator, width: 0.5)),
      ),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: Gap.sm),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Gap.page, Gap.sm, Gap.page, 0),
          child: child,
        ),
      ),
    );
  }
}
