import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/sync/sync_service.dart';
import '../theme/app_theme.dart';

/// Çevrimdışıyken liste ekranlarının üstünde görünen ince şerit.
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final sync = context.read<SyncService>();
    return ValueListenableBuilder<SyncState>(
      valueListenable: sync.state,
      builder: (context, state, _) {
        final show = state.isOffline;
        return AnimatedSize(
          duration: const Duration(milliseconds: 200),
          child: !show
              ? const SizedBox(width: double.infinity)
              : Container(
                  width: double.infinity,
                  color: Theme.of(context).brightness == Brightness.dark
                      ? AppColors.darkSurfaceHigh
                      : AppColors.navy,
                  padding: const EdgeInsets.symmetric(horizontal: Gap.lg, vertical: 6),
                  child: const Row(
                    children: [
                      Icon(Icons.cloud_off_rounded, size: 16, color: Colors.white),
                      SizedBox(width: Gap.sm),
                      Expanded(
                        child: Text(
                          'Çevrimdışısınız. Değişiklikler internet gelince gönderilecek.',
                          style: TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w500),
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
