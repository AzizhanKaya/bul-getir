import 'dart:async';
import 'dart:math' as math;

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
        // izni verdiyse "Kamerayı tekrar dene" ile açar.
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
        _snack('Bu cihazda görselden QR okunamıyor. Kodu elle girebilirsin.');
        await _enterManually();
      }
    } catch (e) {
      debugPrint('Görsel okunamadı: $e');
      if (mounted) _snack('Görsel okunamadı. Başka bir görsel dene.');
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _enterManually() async {
    final id = await showDialog<String>(context: context, builder: (_) => const _ManualCodeDialog());
    if (id != null && mounted) _open(id);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        title: const Text(
          'QR okut',
          style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700),
        ),
        actions: [
          ValueListenableBuilder<MobileScannerState>(
            valueListenable: _controller,
            builder: (context, state, _) {
              if (!state.isRunning || state.torchState == TorchState.unavailable) return const SizedBox.shrink();
              final on = state.torchState == TorchState.on;
              return IconButton(
                tooltip: on ? 'Feneri kapat' : 'Feneri aç',
                icon: Icon(on ? Icons.flash_on_rounded : Icons.flash_off_rounded),
                onPressed: () => unawaited(_controller.toggleTorch()),
              );
            },
          ),
          const SizedBox(width: Gap.xs),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.biggest;
          final side = math.min(size.width * 0.68, 280.0);
          final window = Rect.fromCenter(center: Offset(size.width / 2, size.height * 0.42), width: side, height: side);
          return Stack(
            fit: StackFit.expand,
            children: [
              MobileScanner(
                controller: _controller,
                onDetect: _onDetect,
                placeholderBuilder: (_) => const ColoredBox(color: Colors.black),
                errorBuilder: (_, _) => const ColoredBox(color: Colors.black),
              ),
              ValueListenableBuilder<MobileScannerState>(
                valueListenable: _controller,
                builder: (context, state, _) {
                  final error = state.error;
                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      if (error != null)
                        _CameraFallback(
                          error: error,
                          busy: _picking,
                          onGallery: _pickFromGallery,
                          onManual: _enterManually,
                          onRetry: _restart,
                        )
                      else ...[
                        IgnorePointer(child: CustomPaint(painter: _ScanWindowPainter(window))),
                        if (!state.isRunning)
                          Positioned.fromRect(
                            rect: window,
                            child: const Center(child: CircularProgressIndicator(color: Colors.white)),
                          ),
                        Positioned(
                          left: Gap.xl,
                          right: Gap.xl,
                          top: window.bottom + Gap.xl,
                          child: const Text(
                            'Etiketteki QR kodu çerçeveye getir',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600),
                          ),
                        ),
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          child: SafeArea(
                            top: false,
                            minimum: const EdgeInsets.only(bottom: Gap.lg),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: Gap.lg),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: _GlassButton(
                                      icon: Icons.photo_library_outlined,
                                      label: 'Galeriden seç',
                                      busy: _picking,
                                      onPressed: _pickFromGallery,
                                    ),
                                  ),
                                  const SizedBox(width: Gap.md),
                                  Expanded(
                                    child: _GlassButton(
                                      icon: Icons.keyboard_alt_outlined,
                                      label: 'Kodu elle gir',
                                      onPressed: _enterManually,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Kamera önizlemesinin üstünde, ortası yuvarlak köşeli açık karartma.
class _ScanWindowPainter extends CustomPainter {
  _ScanWindowPainter(this.window);
  final Rect window;

  @override
  void paint(Canvas canvas, Size size) {
    final hole = RRect.fromRectAndRadius(window, const Radius.circular(24));
    final shade = Path.combine(PathOperation.difference, Path()..addRect(Offset.zero & size), Path()..addRRect(hole));
    canvas.drawPath(shade, Paint()..color = Colors.black.withValues(alpha: 0.55));
    canvas.drawRRect(
      hole,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
  }

  @override
  bool shouldRepaint(_ScanWindowPainter old) => old.window != window;
}

/// Kamera görüntüsü üzerinde yarı saydam düğme.
class _GlassButton extends StatelessWidget {
  const _GlassButton({required this.icon, required this.label, required this.onPressed, this.busy = false});

  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      style: FilledButton.styleFrom(
        backgroundColor: Colors.white.withValues(alpha: 0.16),
        foregroundColor: Colors.white,
        minimumSize: const Size(0, 52),
        padding: const EdgeInsets.symmetric(horizontal: Gap.md),
        side: BorderSide(color: Colors.white.withValues(alpha: 0.28)),
        textStyle: Theme.of(context).textTheme.labelLarge?.copyWith(fontSize: 15, fontWeight: FontWeight.w600),
      ),
      onPressed: busy ? null : onPressed,
      icon: busy
          ? const SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white),
            )
          : Icon(icon, size: 20),
      label: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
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
    final (IconData icon, String title, String message) = switch (error.errorCode) {
      MobileScannerErrorCode.permissionDenied => (
        Icons.no_photography_outlined,
        'Kamera izni verilmedi',
        'QR okutmak için Ayarlar > Bul-Getir > Kamera iznini aç. Bu arada QR görselini galeriden seçebilir ya da kodu elle girebilirsin.',
      ),
      MobileScannerErrorCode.unsupported => (
        Icons.videocam_off_outlined,
        'Kamera kullanılamıyor',
        'Bu cihazda kamera bulunamadı (ör. simülatör). QR görselini galeriden seçebilir ya da kodu elle girebilirsin.',
      ),
      _ => (
        Icons.error_outline_rounded,
        'Kamera açılamadı',
        'Kamerayı başlatırken bir sorun oluştu. QR görselini galeriden seçebilir ya da kodu elle girebilirsin.',
      ),
    };
    final canRetry = error.errorCode != MobileScannerErrorCode.unsupported;
    return ColoredBox(
      color: AppColors.navyDeep,
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(Gap.xl, kToolbarHeight, Gap.xl, Gap.xl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.10), shape: BoxShape.circle),
                      child: Icon(icon, size: 34, color: Colors.white),
                    ),
                  ),
                  const SizedBox(height: Gap.lg),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: Gap.sm),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.darkInkMuted, fontSize: 15, height: 1.4),
                  ),
                  const SizedBox(height: Gap.xl),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppColors.navy,
                      disabledBackgroundColor: Colors.white.withValues(alpha: 0.5),
                    ),
                    onPressed: busy ? null : onGallery,
                    icon: busy
                        ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2.2))
                        : const Icon(Icons.photo_library_outlined),
                    label: const Text('Galeriden seç'),
                  ),
                  const SizedBox(height: Gap.md),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: BorderSide(color: Colors.white.withValues(alpha: 0.4)),
                    ),
                    onPressed: onManual,
                    icon: const Icon(Icons.keyboard_alt_outlined),
                    label: const Text('Kodu elle gir'),
                  ),
                  if (canRetry) ...[
                    const SizedBox(height: Gap.sm),
                    TextButton(
                      style: TextButton.styleFrom(foregroundColor: Colors.white, minimumSize: const Size(44, 48)),
                      onPressed: onRetry,
                      child: const Text('Kamerayı tekrar dene'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Bağlantıyı ya da etiket kodunu elle girme penceresi.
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
      setState(() => _error = 'Geçerli bir bağlantı ya da kod gir');
      return;
    }
    Navigator.pop(context, id);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      title: const Text('Kodu elle gir'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Etiket bağlantısını (bulgetir://app/tag/…) ya da yalnızca etiket kodunu yaz.',
            style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: Gap.md),
          TextField(
            controller: _text,
            autofocus: true,
            autocorrect: false,
            enableSuggestions: false,
            keyboardType: TextInputType.url,
            textInputAction: TextInputAction.go,
            onSubmitted: (_) => _submit(),
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
            decoration: InputDecoration(
              hintText: 'Bağlantı veya kod',
              errorText: _error,
              errorMaxLines: 2,
              suffixIcon: IconButton(
                tooltip: 'Yapıştır',
                icon: const Icon(Icons.content_paste_rounded),
                onPressed: _paste,
              ),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Vazgeç')),
        TextButton(onPressed: _submit, child: const Text('Aç')),
      ],
    );
  }
}
