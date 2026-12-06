import 'dart:async';
import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart'
    show
        CupertinoActivityIndicator,
        CupertinoAlertDialog,
        CupertinoDialogAction,
        CupertinoNavigationBar,
        CupertinoTextField,
        CupertinoTheme,
        CupertinoThemeData,
        showCupertinoDialog;
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart'
    show
        BarcodeCapture,
        BarcodeFormat,
        DetectionSpeed,
        MobileScanner,
        MobileScannerBarcodeException,
        MobileScannerController,
        MobileScannerErrorCode,
        MobileScannerException,
        MobileScannerState,
        TorchState;

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_icons.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/ios_page.dart';
import 'tag_utils.dart';

/// QR okutma: kamera ile tarama; kamera yoksa veya izin verilmediyse
/// galeriden görsel seçme ve kodu elle girme.
class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> with WidgetsBindingObserver {
  // Kamera elle başlatılır: otomatik başlatma MobileScanner'ın initState'i
  // içinde senkron durum bildirimi yapıp derleme sırasında yeniden çizim tetikler.
  final MobileScannerController _controller = MobileScannerController(
    autoStart: false,
    formats: const [BarcodeFormat.qrCode],
    detectionSpeed: DetectionSpeed.normal,
  );

  bool _handled = false;
  bool _picking = false;
  String? _lastInvalid;
  DateTime _lastInvalidAt = DateTime(0);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_restart());
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_controller.dispose());
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final value = _controller.value;
    if (!value.isInitialized || _handled) return;
    switch (state) {
      case AppLifecycleState.resumed:
        // Yalnızca arka plana geçerken durdurulan kamera yeniden açılır. Hata
        // durumunda her dönüşte denemek alternatif paneli titretir; kullanıcı
        // izni verdiyse "Kamerayı tekrar deneyin" ile açar.
        if (!value.isRunning && !value.isStarting && value.error == null) unawaited(_restart());
      case AppLifecycleState.inactive:
        if (value.isRunning) unawaited(_controller.stop());
      case AppLifecycleState.detached:
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
        break;
    }
  }

  Future<void> _restart() async {
    try {
      await _controller.start();
    } catch (e) {
      debugPrint('Kamera başlatılamadı: $e');
    }
  }

  void _onDetect(BarcodeCapture capture) {
    if (_handled || !mounted) return;
    String? invalid;
    for (final barcode in capture.barcodes) {
      final raw = barcode.rawValue;
      if (raw == null || raw.isEmpty) continue;
      final id = TagText.parseLink(raw);
      if (id != null) {
        _open(id);
        return;
      }
      invalid = raw;
    }
    if (invalid == null) return;
    // Aynı geçersiz kod kamerada kaldıkça uyarıyı tekrarlama.
    final now = DateTime.now();
    if (invalid == _lastInvalid && now.difference(_lastInvalidAt) < const Duration(seconds: 4)) return;
    _lastInvalid = invalid;
    _lastInvalidAt = now;
    _snack('Bu bir Bul-Getir etiketi değil');
  }

  void _open(String tagId) {
    if (_handled) return;
    _handled = true;
    unawaited(HapticFeedback.mediumImpact());
    unawaited(_controller.stop().catchError((Object _) {}));
    context.pushReplacement('/tag/$tagId');
  }

  void _snack(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text), duration: const Duration(seconds: 3)));
  }

  Future<void> _pickFromGallery() async {
    if (_picking) return;
    setState(() => _picking = true);
    try {
      final file = await ImagePicker().pickImage(source: ImageSource.gallery);
      if (file == null || !mounted) return;
      final capture = await _controller.analyzeImage(file.path, formats: const [BarcodeFormat.qrCode]);
      if (!mounted) return;
      final raws = [for (final b in capture?.barcodes ?? const []) ?b.rawValue];
      if (raws.isEmpty) {
        _snack('Görselde QR kod bulunamadı');
        return;
      }
      for (final raw in raws) {
        final id = TagText.parseLink(raw);
        if (id != null) {
          _open(id);
          return;
        }
      }
      _snack('Bu bir Bul-Getir etiketi değil');
    } on MobileScannerBarcodeException {
      if (mounted) _snack('Görselde QR kod bulunamadı');
    } on UnsupportedError catch (e) {
      // mobile_scanner, iOS simülatöründe dosyadan QR okumayı desteklemiyor.
      debugPrint('Görselden okuma desteklenmiyor: $e');
      if (mounted) {
        _snack('Bu cihazda görselden QR okunamıyor. Kodu elle girebilirsiniz.');
        await _enterManually();
      }
    } catch (e) {
      debugPrint('Görsel okunamadı: $e');
      if (mounted) _snack('Görsel okunamadı. Başka bir görsel deneyin.');
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _enterManually() async {
    final id = await showCupertinoDialog<String>(
      context: context,
      barrierDismissible: true,
      builder: (_) => const _ManualCodeDialog(),
    );
    if (id != null && mounted) _open(id);
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<MobileScannerState>(
      valueListenable: _controller,
      builder: (context, state, _) {
        final error = state.error;
        return Stack(
          fit: StackFit.expand,
          children: [
            const ColoredBox(color: Colors.black),
            MobileScanner(
              controller: _controller,
              onDetect: _onDetect,
              placeholderBuilder: (_) => const ColoredBox(color: Colors.black),
              errorBuilder: (_, _) => const ColoredBox(color: Colors.black),
            ),
            if (error == null)
              _CameraChrome(
                state: state,
                picking: _picking,
                onGallery: _pickFromGallery,
                onManual: _enterManually,
                onTorch: () => unawaited(_controller.toggleTorch()),
              )
            else
              _CameraFallback(
                error: error,
                busy: _picking,
                onGallery: _pickFromGallery,
                onManual: _enterManually,
                onRetry: _restart,
              ),
          ],
        );
      },
    );
  }
}

/// Kamera açıkken: saydam gezinme çubuğu, ortada vizör, altta yuvarlak düğmeler.
/// Kamera görüntüsü üzerinde her zaman koyu görünüm kullanılır.
class _CameraChrome extends StatelessWidget {
  const _CameraChrome({
    required this.state,
    required this.picking,
    required this.onGallery,
    required this.onManual,
    required this.onTorch,
  });

  final MobileScannerState state;
  final bool picking;
  final VoidCallback onGallery;
  final VoidCallback onManual;
  final VoidCallback onTorch;

  @override
  Widget build(BuildContext context) {
    final torchAvailable = state.isRunning && state.torchState != TorchState.unavailable;
    final torchOn = state.torchState == TorchState.on;
    return Theme(
      data: AppTheme.dark(),
      child: CupertinoTheme(
        data: const CupertinoThemeData(brightness: Brightness.dark, primaryColor: Colors.white),
        child: Scaffold(
          backgroundColor: Colors.transparent,
          extendBodyBehindAppBar: true,
          appBar: CupertinoNavigationBar(
            middle: Text('QR okut', style: AppText.headline.copyWith(color: Colors.white)),
            backgroundColor: Colors.transparent,
            border: null,
            brightness: Brightness.dark,
            automaticBackgroundVisibility: false,
            enableBackgroundFilterBlur: false,
          ),
          body: LayoutBuilder(
            builder: (context, constraints) {
              final size = constraints.biggest;
              final side = math.min(size.width * 0.68, 280.0);
              final window = Rect.fromCenter(
                center: Offset(size.width / 2, size.height * 0.42),
                width: side,
                height: side,
              );
              return Stack(
                fit: StackFit.expand,
                children: [
                  IgnorePointer(child: CustomPaint(painter: _ViewfinderPainter(window))),
                  if (!state.isRunning)
                    Positioned.fromRect(
                      rect: window,
                      child: const Center(child: CupertinoActivityIndicator(color: Colors.white, radius: 13)),
                    ),
                  Positioned(
                    left: Gap.xxl,
                    right: Gap.xxl,
                    top: window.bottom + Gap.xl,
                    child: Text(
                      'Etiketteki QR kodu çerçeveye getirin',
                      textAlign: TextAlign.center,
                      style: AppText.headline.copyWith(color: Colors.white),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: SafeArea(
                      top: false,
                      minimum: const EdgeInsets.only(bottom: Gap.xl),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _RoundButton(
                            icon: AppIcons.photo,
                            label: 'Fotoğraflar',
                            semanticLabel: 'Fotoğraflardan seçin',
                            busy: picking,
                            onPressed: onGallery,
                          ),
                          if (torchAvailable)
                            _RoundButton(
                              icon: torchOn ? AppIcons.torchOn : AppIcons.torch,
                              label: 'Fener',
                              semanticLabel: torchOn ? 'Feneri kapatın' : 'Feneri açın',
                              selected: torchOn,
                              onPressed: onTorch,
                            ),
                          _RoundButton(
                            icon: AppIcons.keyboard,
                            label: 'Elle girin',
                            semanticLabel: 'Kodu elle girin',
                            onPressed: onManual,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Vizör: dışı karartılmış, köşeleri dört beyaz köşebentle çizilmiş kare.
class _ViewfinderPainter extends CustomPainter {
  _ViewfinderPainter(this.window);
  final Rect window;

  static const double radius = 20;
  static const double bracket = 34;
  static const double stroke = 3;

  @override
  void paint(Canvas canvas, Size size) {
    final hole = RRect.fromRectAndRadius(window, const Radius.circular(radius));
    final shade = Path.combine(PathOperation.difference, Path()..addRect(Offset.zero & size), Path()..addRRect(hole));
    canvas.drawPath(shade, Paint()..color = Colors.black.withValues(alpha: 0.5));

    final paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    const r = radius;
    final l = window.left, t = window.top, rt = window.right, b = window.bottom;
    // Sol üst, sağ üst, sağ alt, sol alt.
    canvas.drawPath(
      Path()
        ..moveTo(l, t + bracket)
        ..lineTo(l, t + r)
        ..arcToPoint(Offset(l + r, t), radius: const Radius.circular(r))
        ..lineTo(l + bracket, t),
      paint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(rt - bracket, t)
        ..lineTo(rt - r, t)
        ..arcToPoint(Offset(rt, t + r), radius: const Radius.circular(r))
        ..lineTo(rt, t + bracket),
      paint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(rt, b - bracket)
        ..lineTo(rt, b - r)
        ..arcToPoint(Offset(rt - r, b), radius: const Radius.circular(r))
        ..lineTo(rt - bracket, b),
      paint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(l + bracket, b)
        ..lineTo(l + r, b)
        ..arcToPoint(Offset(l, b - r), radius: const Radius.circular(r))
        ..lineTo(l, b - bracket),
      paint,
    );
  }

  @override
  bool shouldRepaint(_ViewfinderPainter old) => old.window != window;
}

/// Kamera görüntüsü üzerinde 56 pt yuvarlak düğme ve altında kısa etiket.
class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.icon,
    required this.label,
    required this.semanticLabel,
    required this.onPressed,
    this.busy = false,
    this.selected = false,
  });

  final IconData icon;
  final String label;
  final String semanticLabel;
  final VoidCallback onPressed;
  final bool busy;
  final bool selected;

  static const double size = 56;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: !busy,
      selected: selected,
      label: semanticLabel,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: busy ? null : onPressed,
        child: SizedBox(
          width: 88,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: size,
                height: size,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected ? Colors.white : Colors.white.withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                ),
                child: busy
                    ? const CupertinoActivityIndicator(color: Colors.white)
                    : Icon(icon, size: 24, color: selected ? Colors.black : Colors.white),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.caption1.copyWith(color: Colors.white),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Kamera kullanılamadığında (izin yok, simülatör, hata) gösterilen alternatifler.
class _CameraFallback extends StatelessWidget {
  const _CameraFallback({
    required this.error,
    required this.busy,
    required this.onGallery,
    required this.onManual,
    required this.onRetry,
  });

  final MobileScannerException error;
  final bool busy;
  final VoidCallback onGallery;
  final VoidCallback onManual;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    const alternatives = 'QR görselini fotoğraflarınızdan seçebilir ya da kodu elle girebilirsiniz.';
    final (String title, String message) = switch (error.errorCode) {
      MobileScannerErrorCode.permissionDenied => (
        'Kamera izni verilmedi',
        'QR okutmak için Ayarlar > Bul-Getir bölümünden kamera iznini açın. Bu arada $alternatives',
      ),
      MobileScannerErrorCode.unsupported => (
        'Kamera kullanılamıyor',
        'Bu cihazda kamera bulunamadı. $alternatives',
      ),
      _ => (
        'Kamera açılamadı',
        'Kamera başlatılırken bir sorun oluştu. $alternatives',
      ),
    };
    final canRetry = error.errorCode != MobileScannerErrorCode.unsupported;
    final p = AppPalette.of(context);
    return InlinePage(
      title: 'QR okut',
      grouped: false,
      body: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: EmptyState(
              icon: AppIcons.camera,
              title: title,
              message: message,
              action: SizedBox(
                width: 300,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FilledButton.icon(
                      onPressed: busy ? null : onGallery,
                      icon: busy
                          ? CupertinoActivityIndicator(color: p.tertiaryLabel)
                          : const Icon(AppIcons.photo, size: 20),
                      label: const Text('Fotoğraflardan seçin'),
                    ),
                    const SizedBox(height: Gap.md),
                    OutlinedButton.icon(
                      onPressed: onManual,
                      icon: const Icon(AppIcons.keyboard, size: 20),
                      label: const Text('Kodu elle girin'),
                    ),
                    if (canRetry) ...[
                      const SizedBox(height: Gap.sm),
                      TextButton(onPressed: onRetry, child: const Text('Kamerayı tekrar deneyin')),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Bağlantıyı ya da etiket kodunu elle girme penceresi (iOS uyarı penceresi).
class _ManualCodeDialog extends StatefulWidget {
  const _ManualCodeDialog();

  @override
  State<_ManualCodeDialog> createState() => _ManualCodeDialogState();
}

class _ManualCodeDialogState extends State<_ManualCodeDialog> {
  final _text = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final value = data?.text?.trim();
    if (value == null || value.isEmpty || !mounted) return;
    setState(() {
      _text.text = value;
      _error = null;
    });
  }

  void _submit() {
    final id = TagText.parseInput(_text.text);
    if (id == null) {
      setState(() => _error = 'Bu bir Bul-Getir etiketi değil. Bağlantıyı ya da kodu kontrol edin.');
      return;
    }
    Navigator.pop(context, id);
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return CupertinoAlertDialog(
      title: const Text('Kodu elle girin'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: Gap.xs),
          const Text('Etiket bağlantısını (bulgetir://app/tag/…) ya da yalnızca etiket kodunu yazın.'),
          const SizedBox(height: Gap.md),
          CupertinoTextField(
            controller: _text,
            autofocus: true,
            autocorrect: false,
            enableSuggestions: false,
            keyboardType: TextInputType.url,
            textInputAction: TextInputAction.go,
            placeholder: 'Bağlantı veya kod',
            style: AppText.subheadline.copyWith(color: p.label),
            placeholderStyle: AppText.subheadline.copyWith(color: p.placeholder),
            cursorColor: p.tint,
            onSubmitted: (_) => _submit(),
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
            suffix: Semantics(
              button: true,
              label: 'Yapıştırın',
              excludeSemantics: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _paste,
                child: SizedBox(
                  width: Gap.minTap,
                  height: 34,
                  child: Icon(AppIcons.paste, size: 18, color: p.tint),
                ),
              ),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: Gap.sm),
            Text(_error!, style: AppText.footnote.copyWith(color: p.danger)),
          ],
        ],
      ),
      actions: [
        CupertinoDialogAction(onPressed: () => Navigator.pop(context), child: const Text('Vazgeç')),
        CupertinoDialogAction(isDefaultAction: true, onPressed: _submit, child: const Text('Açın')),
      ],
    );
  }
}
