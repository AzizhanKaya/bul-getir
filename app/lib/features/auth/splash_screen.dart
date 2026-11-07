import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/app_config.dart';
import '../../core/theme/app_theme.dart';
import 'auth_widgets.dart';

/// Oturum durumu belirlenene kadar gösterilen açılış ekranı
/// (sunumun kapak slaytı: lacivert zemin, beyaz başlık, turuncu alt yazı).
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.navy,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Gap.xl),
            child: Column(
              children: [
                const Spacer(flex: 3),
                const BrandMark(size: 72),
                const SizedBox(height: Gap.xl),
                Text(
                  AppConfig.appName,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineMedium?.copyWith(
                    color: Colors.white,
                    fontSize: 40,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.8,
                  ),
                ),
                const SizedBox(height: Gap.sm),
                const Text(
                  AppConfig.appTagline,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.lost, fontSize: 16, fontWeight: FontWeight.w600),
                ),
                const Spacer(flex: 4),
                SizedBox.square(
                  dimension: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.4,
                    color: Colors.white.withValues(alpha: 0.8),
                    semanticsLabel: 'Yükleniyor',
                  ),
                ),
                const SizedBox(height: Gap.xxl),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
