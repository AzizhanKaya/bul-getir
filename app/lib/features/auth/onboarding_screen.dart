import 'dart:math' as math;

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_icons.dart';
import '../../core/widgets/glyph_icon.dart';
import '../../core/widgets/illustration.dart';
import '../../data/repositories/settings_controller.dart';
import 'auth_widgets.dart';

/// İlk açılışta gösterilen üç sayfalık tanıtım: kaybeden, bulan, eşleşme.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

enum _Tone { lost, found, match }

class _Page {
  const _Page({
    required this.illustration,
    required this.glyph,
    required this.tone,
    required this.title,
    required this.body,
  });

  final Illustrations illustration;
  final IconData glyph;
  final _Tone tone;
  final String title;
  final String body;
}

const _pages = [
  _Page(
    illustration: Illustrations.onboardingLost,
    glyph: AppIcons.lost,
    tone: _Tone.lost,
    title: 'Eşyanızı mı kaybettiniz?',
    body: 'Kütüphanede unuttuğunuz kulaklık için fotoğraf ve konumla bir Kayıp ilanı açın.',
  ),
  _Page(
    illustration: Illustrations.onboardingFound,
    glyph: AppIcons.found,
    tone: _Tone.found,
    title: 'Bir eşya mı buldunuz?',
    body: 'Yemekhanede bulduğunuz öğrenci kartının fotoğrafını çekin, yerini haritada işaretleyin.',
  ),
  _Page(
    illustration: Illustrations.onboardingMatch,
    glyph: AppIcons.match,
    tone: _Tone.match,
    title: 'Eşleşme ve teslim',
    body: 'Benzer bir ilan eklenince size bildirim gelir. '
        'Uygulama içinden yazışıp eşyayı teslim edersiniz; ilan kapanır.',
  ),
];

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _controller = PageController();
  int _index = 0;
  bool _finishing = false;

  bool get _isLast => _index == _pages.length - 1;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _goTo(int page) {
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.jumpToPage(page);
    } else {
      _controller.animateToPage(page, duration: const Duration(milliseconds: 320), curve: Curves.easeOutCubic);
    }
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
    final p = AppPalette.of(context);
    return PopScope(
      canPop: _index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _goTo(_index - 1);
      },
      child: StatusBarStyle(
        child: Scaffold(
          backgroundColor: p.background,
          body: SafeArea(
            child: Column(
              children: [
                SizedBox(
                  height: Gap.minTap,
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Padding(
                      padding: const EdgeInsets.only(right: Gap.xs),
                      child: Visibility(
                        visible: !_isLast,
                        maintainSize: true,
                        maintainAnimation: true,
                        maintainState: true,
                        child: TextButton(onPressed: _finish, child: const Text('Atla')),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: PageView.builder(
                    controller: _controller,
                    itemCount: _pages.length,
                    onPageChanged: (i) => setState(() => _index = i),
                    itemBuilder: (context, i) => _PageView(page: _pages[i]),
                  ),
                ),
                const SizedBox(height: Gap.lg),
                _PageDots(count: _pages.length, index: _index),
                const SizedBox(height: Gap.xl),
                Padding(
                  padding: const EdgeInsets.fromLTRB(Gap.xl, 0, Gap.xl, Gap.md),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: _isLast ? _finish : () => _goTo(_index + 1),
                        child: Text(_isLast ? 'Başlayın' : 'Devam'),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PageView extends StatelessWidget {
  const _PageView({required this.page});

  final _Page page;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final tone = switch (page.tone) {
      _Tone.lost => p.lost,
      _Tone.found => p.found,
      _Tone.match => p.match,
    };
    return LayoutBuilder(
      builder: (context, constraints) {
        final art = math.min(280.0, math.max(120.0, constraints.maxHeight * 0.48));
        return SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Gap.xxl, vertical: Gap.lg),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Illustration(page.illustration, fallback: AppGlyph.icon(page.glyph), height: art, tint: tone),
                  const SizedBox(height: Gap.xxl),
                  Semantics(
                    header: true,
                    child: Text(
                      page.title,
                      textAlign: TextAlign.center,
                      style: AppText.title1.copyWith(color: p.label),
                    ),
                  ),
                  const SizedBox(height: Gap.md),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 360),
                    child: Text(
                      page.body,
                      textAlign: TextAlign.center,
                      style: AppText.body.copyWith(color: p.secondaryLabel),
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

/// iOS sayfa göstergesi: eşit boyutlu noktalar, geçerli sayfa koyu.
class _PageDots extends StatelessWidget {
  const _PageDots({required this.count, required this.index});

  final int count;
  final int index;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final duration = MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 200);
    return Semantics(
      label: 'Sayfa ${index + 1} / $count',
      excludeSemantics: true,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < count; i++)
            AnimatedContainer(
              duration: duration,
              curve: Curves.easeOut,
              margin: const EdgeInsets.symmetric(horizontal: 4.5),
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: i == index ? p.label : p.label.withValues(alpha: 0.22),
                shape: BoxShape.circle,
              ),
            ),
        ],
      ),
    );
  }
}
