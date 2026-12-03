import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/sync/sync_service.dart';
import '../theme/app_theme.dart';
import 'app_icons.dart';

/// Çevrimdışıyken listelerin üstünde görünen sade şerit.
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final sync = context.read<SyncService>();
    final p = AppPalette.of(context);
    return ValueListenableBuilder<SyncState>(
      valueListenable: sync.state,
      builder: (context, state, _) {
        return AnimatedSize(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          child: !state.isOffline
              ? const SizedBox(width: double.infinity)
              : Container(
                  width: double.infinity,
                  margin: const EdgeInsets.fromLTRB(Gap.page, Gap.xs, Gap.page, Gap.sm),
                  padding: const EdgeInsets.symmetric(horizontal: Gap.md, vertical: Gap.sm),
                  decoration: BoxDecoration(color: p.tertiaryFill, borderRadius: BorderRadius.circular(Gap.radius)),
                  child: Row(
                    children: [
                      Icon(AppIcons.offline, size: 16, color: p.secondaryLabel),
                      const SizedBox(width: Gap.sm),
                      Expanded(
                        child: Text(
                          'Çevrimdışısınız. Değişiklikleriniz bağlantı gelince gönderilecek.',
                          style: AppText.footnote.copyWith(color: p.secondaryLabel),
                        ),
                      ),
                    ],
                  ),
                ),
        );
      },
    );
  }
}
