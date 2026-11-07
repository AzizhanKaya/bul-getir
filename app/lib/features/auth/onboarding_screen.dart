import 'dart:math' as math;

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/config/app_config.dart';
import '../../core/theme/app_theme.dart';
import '../../data/repositories/settings_controller.dart';

/// İlk açılışta gösterilen tanıtım: "Nasıl çalışır: üç adımda eşleşme".
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingStep {
  const _OnboardingStep({
    required this.color,
    required this.soft,
    required this.softDark,
    required this.icon,
    required this.satellites,
    required this.label,
    required this.title,
    required this.body,
  });

  final Color color;
  final Color soft;
  final Color softDark;
  final IconData icon;
  final List<IconData> satellites;
  final String label;
  final String title;
  final String body;
}

const _steps = [
  _OnboardingStep(
    color: AppColors.lost,
    soft: AppColors.lostSoft,
    softDark: AppColors.lostSoftDark,
    icon: Icons.headphones_rounded,
    satellites: [Icons.photo_camera_rounded, Icons.place_rounded],
    label: 'Kayıp',
    title: 'Kaybeden ilan açar',
    body: 'Ayşe kütüphanede kulaklığını unutur. Fotoğraf ve konumla bir Kayıp ilanı girer.',
  ),
  _OnboardingStep(
    color: AppColors.found,
    soft: AppColors.foundSoft,
    softDark: AppColors.foundSoftDark,
    icon: Icons.badge_rounded,
    satellites: [Icons.photo_camera_rounded, Icons.map_rounded],
    label: 'Bulundu',
    title: 'Bulan ilan girer',
    body: 'Mehmet yemekhanede bir öğrenci kartı bulur. Fotoğrafını çeker, yerini haritada işaretler.',
  ),
  _OnboardingStep(
    color: AppColors.resolved,
    soft: AppColors.resolvedSoft,
    softDark: AppColors.resolvedSoftDark,
    icon: Icons.handshake_rounded,
    satellites: [Icons.notifications_active_rounded, Icons.chat_bubble_rounded],
    label: 'Teslim edildi',
    title: 'Eşleşme ve teslim',
    body: 'Benzer ilan bildirimi gelir. Uygulama içinden mesajlaşıp eşyayı teslim ederler; ilan kapanır.',
  ),
];

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _controller = PageController();
  int _index = 0;
  bool _finishing = false;

  bool get _isLast => _index == _steps.length - 1;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _goTo(int page) {
    _controller.animateToPage(page, duration: const Duration(milliseconds: 320), curve: Curves.easeOutCubic);
  }

  Future<void> _finish() async {
    if (_finishing) return;
    _finishing = true;
    final settings = context.read<SettingsController>();
    final router = GoRouter.of(context);
    try {
      await settings.setOnboarded();
    } catch (e) {
      debugPrint('Tanıtım durumu kaydedilemedi: $e');
    }
    // Yönlendirici de /login'e geçirir; ekran hâlâ açıksa elle yönlendir.
    if (mounted) router.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final step = _steps[_index];
    return PopScope(
      canPop: _index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _goTo(_index - 1);
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(Gap.lg, Gap.xs, Gap.sm, 0),
                child: SizedBox(
                  height: 48,
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          AppConfig.appName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                        ),
                      ),
                      Visibility(
                        visible: !_isLast,
                        maintainSize: true,
                        maintainAnimation: true,
                        maintainState: true,
                        child: TextButton(
                          onPressed: _finish,
                          style: TextButton.styleFrom(
                            minimumSize: const Size(64, 44),
                            foregroundColor: theme.colorScheme.onSurfaceVariant,
                          ),
                          child: const Text('Atla'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _controller,
                  itemCount: _steps.length,
                  onPageChanged: (i) => setState(() => _index = i),
                  itemBuilder: (context, i) => _StepPage(step: _steps[i], number: i + 1),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(Gap.lg, Gap.sm, Gap.lg, Gap.lg),
                child: Column(
                  children: [
                    _PageDots(count: _steps.length, index: _index, color: step.color),
                    const SizedBox(height: Gap.xl),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: _isLast ? _finish : () => _goTo(_index + 1),
                        child: Text(_isLast ? 'Başlayalım' : 'Devam'),
                      ),
                    ),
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

class _StepPage extends StatelessWidget {
  const _StepPage({required this.step, required this.number});

  final _OnboardingStep step;
  final int number;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final art = math.min(260.0, math.max(140.0, constraints.maxHeight * 0.46));
        return SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Gap.xl, vertical: Gap.lg),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _StepIllustration(step: step, size: art),
                  const SizedBox(height: Gap.xxl),
                  Text(
                    '$number. adım · ${step.label}',
                    style: theme.textTheme.labelLarge?.copyWith(color: step.color, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: Gap.sm),
                  Text(step.title, textAlign: TextAlign.center, style: theme.textTheme.headlineSmall),
                  const SizedBox(height: Gap.md),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 360),
                    child: Text(
                      step.body,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        height: 1.45,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Renkli halkalar içinde büyük ikon ve iki küçük yardımcı ikon.
class _StepIllustration extends StatelessWidget {
  const _StepIllustration({required this.step, required this.size});

  final _OnboardingStep step;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final satellite = size * 0.26;

    Widget bubble(IconData icon, Alignment alignment) => Align(
          alignment: alignment,
          child: Container(
            width: satellite,
            height: satellite,
            decoration: BoxDecoration(
              color: scheme.surface,
              shape: BoxShape.circle,
              border: Border.all(color: scheme.outlineVariant),
            ),
            child: Icon(icon, color: step.color, size: satellite * 0.46),
          ),
        );

    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: Stack(
          children: [
            Center(
              child: Container(
                width: size,
                height: size,
                decoration: BoxDecoration(color: step.color.withValues(alpha: 0.07), shape: BoxShape.circle),
              ),
            ),
            Center(
              child: Container(
                width: size * 0.7,
                height: size * 0.7,
                decoration: BoxDecoration(color: dark ? step.softDark : step.soft, shape: BoxShape.circle),
                child: Icon(step.icon, color: step.color, size: size * 0.32),
              ),
            ),
            bubble(step.satellites[0], const Alignment(0.92, -0.78)),
            bubble(step.satellites[1], const Alignment(-0.92, 0.78)),
          ],
        ),
      ),
    );
  }
}

class _PageDots extends StatelessWidget {
  const _PageDots({required this.count, required this.index, required this.color});

  final int count;
  final int index;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final inactive = Theme.of(context).colorScheme.outline;
    return Semantics(
      label: 'Adım ${index + 1} / $count',
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < count; i++)
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOut,
              margin: const EdgeInsets.symmetric(horizontal: 4),
              width: i == index ? 24 : 8,
              height: 8,
              decoration: BoxDecoration(
                color: i == index ? color : inactive,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
        ],
      ),
    );
  }
}
