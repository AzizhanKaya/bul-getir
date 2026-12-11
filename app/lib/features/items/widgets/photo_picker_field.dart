import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoActivityIndicator;
import 'package:flutter/services.dart' show PlatformException;
import 'package:geolocator/geolocator.dart' show Geolocator;
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/app_config.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_icons.dart';
import '../../../core/widgets/ios_dialogs.dart';
import '../../../core/widgets/item_photo.dart';
import '../../../data/models/item.dart';

enum _PhotoAction { camera, library, remove }

/// İlan formundaki 4:3 fotoğraf hücresi. Dokununca iOS eylem sayfası açılır:
/// Kamera / Fotoğraf arşivi / Fotoğrafı kaldırın.
class PhotoPickerField extends StatefulWidget {
  const PhotoPickerField({
    super.key,
    required this.item,
    required this.type,
    required this.onPicked,
    required this.onRemoved,
    this.newPhotoPath,
    this.removed = false,
  });

  /// Kayıtlı ilan (mevcut fotoğrafı göstermek için).
  final Item item;
  final ItemType type;

  /// Bu oturumda seçilen (henüz kaydedilmemiş) fotoğrafın geçici yolu.
  final String? newPhotoPath;

  /// Kayıtlı fotoğraf kaldırıldı mı.
  final bool removed;

  final ValueChanged<String> onPicked;
  final VoidCallback onRemoved;

  @override
  State<PhotoPickerField> createState() => _PhotoPickerFieldState();
}

class _PhotoPickerFieldState extends State<PhotoPickerField> {
  bool _busy = false;
  bool _pressed = false;

  bool get _hasPhoto => widget.newPhotoPath != null || (!widget.removed && widget.item.hasPhoto);

  /// iOS simülatöründe kamera yoktur; eklenti yalnızca İngilizce bir uyarı gösterir.
  static bool get _isIosSimulator {
    try {
      return Platform.isIOS && Platform.environment.containsKey('SIMULATOR_DEVICE_NAME');
    } catch (_) {
      return false;
    }
  }

  Future<void> _showOptions() async {
    FocusScope.of(context).unfocus();
    final action = await showIosActionSheet<_PhotoAction>(
      context,
      actions: [
        const SheetAction(label: 'Kamera', value: _PhotoAction.camera),
        const SheetAction(label: 'Fotoğraf arşivi', value: _PhotoAction.library),
        if (_hasPhoto) const SheetAction(label: 'Fotoğrafı kaldırın', value: _PhotoAction.remove, destructive: true),
      ],
    );
    if (!mounted || action == null) return;
    switch (action) {
      case _PhotoAction.camera:
        await _pick(ImageSource.camera);
      case _PhotoAction.library:
        await _pick(ImageSource.gallery);
      case _PhotoAction.remove:
        widget.onRemoved();
    }
  }

  Future<void> _pick(ImageSource source) async {
    if (!mounted) return;
    if (source == ImageSource.camera && _isIosSimulator) {
      await _cameraUnavailable();
      return;
    }
    setState(() => _busy = true);
    try {
      final file = await ImagePicker().pickImage(
        source: source,
        maxWidth: AppConfig.photoMaxWidth,
        imageQuality: AppConfig.photoQuality,
      );
      if (file != null && mounted) widget.onPicked(file.path);
    } on PlatformException catch (e) {
      if (!mounted) return;
      switch (e.code) {
        case 'camera_access_denied' || 'camera_access_restricted':
          await _askSettings('Kamera izni gerekli', 'Fotoğraf çekmek için Ayarlar\'dan Bul-Getir\'e kamera izni verin.');
        case 'photo_access_denied' || 'photo_access_restricted':
          await _askSettings(
              'Fotoğraf izni gerekli', 'Fotoğraf seçmek için Ayarlar\'dan Bul-Getir\'e fotoğraflara erişim izni verin.');
        case 'no_available_camera':
          await _cameraUnavailable();
        default:
          _snack('Fotoğraf alınamadı. Tekrar deneyin.');
      }
    } catch (_) {
      _snack('Fotoğraf alınamadı. Tekrar deneyin.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _cameraUnavailable() async {
    final library = await showIosConfirm(
      context,
      title: 'Kamera kullanılamıyor',
      message: 'Bu cihazda kamera yok. Fotoğrafı arşivden seçebilirsiniz.',
      confirmLabel: 'Arşivden seçin',
      cancelLabel: 'Tamam',
    );
    if (library && mounted) await _pick(ImageSource.gallery);
  }

  Future<void> _askSettings(String title, String message) async {
    final open = await showIosConfirm(context, title: title, message: message, confirmLabel: 'Ayarlar');
    if (open) await Geolocator.openAppSettings();
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);

    Widget content;
    if (widget.newPhotoPath != null) {
      content = Image.file(
        File(widget.newPhotoPath!),
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _EmptyPhoto(type: widget.type),
      );
    } else if (!widget.removed && widget.item.hasPhoto) {
      content = ItemPhoto(item: widget.item.copyWith(type: widget.type), borderRadius: 0);
    } else {
      content = _EmptyPhoto(type: widget.type);
    }

    return Semantics(
      button: true,
      label: _hasPhoto ? 'Fotoğrafı değiştirin' : 'Fotoğraf ekleyin',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: _busy ? null : _showOptions,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        child: AnimatedOpacity(
          opacity: _pressed ? 0.7 : 1,
          duration: const Duration(milliseconds: 100),
          child: AspectRatio(
            aspectRatio: 4 / 3,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(Gap.radius),
              child: ColoredBox(
                color: p.cell,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    content,
                    if (_hasPhoto)
                      Positioned(
                        right: Gap.md,
                        bottom: Gap.md,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: Gap.md, vertical: 6),
                          decoration: ShapeDecoration(color: p.cell, shape: const StadiumBorder()),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(AppIcons.camera, size: 16, color: p.tint),
                              const SizedBox(width: 6),
                              Text('Değiştirin',
                                  style: AppText.subheadline.copyWith(color: p.tint, fontWeight: FontWeight.w600)),
                            ],
                          ),
                        ),
                      ),
                    if (_busy)
                      ColoredBox(
                        color: p.cell.withValues(alpha: 0.7),
                        child: const Center(child: CupertinoActivityIndicator()),
                      ),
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

class _EmptyPhoto extends StatelessWidget {
  const _EmptyPhoto({required this.type});
  final ItemType type;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.all(Gap.lg),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(AppIcons.camera, color: p.tint, size: 34),
          const SizedBox(height: Gap.sm),
          Text('Fotoğraf ekleyin', style: AppText.headline.copyWith(color: p.tint)),
          const SizedBox(height: 2),
          Text(
            type == ItemType.found
                ? 'Sahibinin eşyasını tanımasını kolaylaştırır.'
                : 'Bulanların eşyanızı tanımasını kolaylaştırır.',
            textAlign: TextAlign.center,
            style: AppText.footnote.copyWith(color: p.secondaryLabel),
          ),
        ],
      ),
    );
  }
}
