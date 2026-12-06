import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoActivityIndicator, CupertinoButton, CupertinoListTile, CupertinoListTileChevron;
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/user_avatar.dart';
import '../../data/models/app_user.dart';

/// Profil sekmesinin üstündeki hücre: Apple hesabı satırı gibi avatar, ad ve
/// e-posta; altında üç sütunlu kısa sayılar.
class ProfileCard extends StatelessWidget {
  const ProfileCard({
    super.key,
    required this.user,
    required this.open,
    required this.resolved,
    required this.favorites,
    this.onAccount,
    this.onItems,
    this.onFavorites,
  });

  final AppUser? user;
  final int open;
  final int resolved;
  final int favorites;
  final VoidCallback? onAccount;
  final VoidCallback? onItems;
  final VoidCallback? onFavorites;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final name = user?.name.trim() ?? '';
    final email = user?.email ?? '';
    return Padding(
      padding: const EdgeInsets.fromLTRB(Gap.page, Gap.sm, Gap.page, Gap.lg),
      child: ClipRSuperellipse(
        borderRadius: BorderRadius.circular(Gap.radius),
        child: ColoredBox(
          color: p.cell,
          child: Column(
            children: [
              CupertinoListTile(
                backgroundColor: p.cell,
                backgroundColorActivated: p.fill,
                padding: const EdgeInsetsDirectional.fromSTEB(Gap.lg, Gap.md, 14, Gap.md),
                leadingSize: 60,
                leadingToTitle: Gap.md,
                leading: UserAvatar(name: name.isEmpty ? (email.isEmpty ? '?' : email) : name, size: 60),
                title: Text(
                  name.isEmpty ? 'Adsız kullanıcı' : name,
                  style: AppText.title3.copyWith(color: p.label),
                ),
                subtitle: email.isEmpty
                    ? null
                    : Text(email, style: AppText.subheadline.copyWith(color: p.secondaryLabel)),
                trailing: onAccount == null ? null : const CupertinoListTileChevron(),
                onTap: onAccount,
              ),
              Padding(
                padding: const EdgeInsets.only(left: Gap.lg),
                child: Container(height: 0.5, color: p.separator),
              ),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _Stat(value: open, label: 'Açık ilanlarım', onTap: onItems),
                    const _StatDivider(),
                    _Stat(value: resolved, label: 'Teslim edilen', onTap: onItems),
                    const _StatDivider(),
                    _Stat(value: favorites, label: 'Favoriler', onTap: onFavorites),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label, this.onTap});

  final int value;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Expanded(
      child: Semantics(
        button: onTap != null,
        label: '$label: $value',
        excludeSemantics: true,
        child: CupertinoButton(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: Gap.xs),
          minimumSize: const Size(Gap.minTap, Gap.minTap),
          onPressed: onTap,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '$value',
                style: AppText.title3.copyWith(
                  color: p.label,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppText.footnote.copyWith(color: p.secondaryLabel),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatDivider extends StatelessWidget {
  const _StatDivider();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Gap.md),
      child: Container(width: 0.5, color: AppPalette.of(context).separator),
    );
  }
}

/// Gruplu bölümde ortalanmış tek eylem satırı (ör. kırmızı "Çıkış yap").
class CenteredActionTile extends StatelessWidget {
  const CenteredActionTile({
    super.key,
    required this.label,
    required this.onTap,
    this.destructive = false,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onTap;
  final bool destructive;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Semantics(
      button: true,
      enabled: onTap != null && !loading,
      label: label,
      excludeSemantics: true,
      child: CupertinoListTile(
        backgroundColor: p.cell,
        backgroundColorActivated: p.fill,
        padding: const EdgeInsetsDirectional.symmetric(horizontal: Gap.lg, vertical: 11),
        title: SizedBox(
          width: double.infinity,
          child: loading
              ? const CupertinoActivityIndicator()
              : Text(
                  label,
                  textAlign: TextAlign.center,
                  style: AppText.body.copyWith(color: destructive ? p.danger : p.tint),
                ),
        ),
        onTap: loading ? null : onTap,
      ),
    );
  }
}

/// Boş durum görünümünü küçük ekranda ve büyük yazıda kaydırılabilir yapar.
class ScrollableEmpty extends StatelessWidget {
  const ScrollableEmpty({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Center(child: child),
        ),
      ),
    );
  }
}
