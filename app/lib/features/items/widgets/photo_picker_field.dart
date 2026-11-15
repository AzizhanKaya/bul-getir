import 'dart:io';

import 'package:flutter/services.dart' show PlatformException;
import 'package:geolocator/geolocator.dart' show Geolocator;
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/app_config.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/item_photo.dart';
import '../../../data/models/item.dart';

enum _PhotoAction { camera, gallery, remove }

/// İlan formundaki büyük fotoğraf alanı. Dokununca Kamera / Galeri /
/// Fotoğrafı kaldır seçenekleri açılır.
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
    final action = await showModalBottomSheet<_PhotoAction>(
      context: context,
      useSafeArea: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Kamera'),
              subtitle: _isIosSimulator ? const Text('Simülatörde kullanılamaz') : null,
              onTap: () => Navigator.pop(context, _PhotoAction.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Galeri'),
              onTap: () => Navigator.pop(context, _PhotoAction.gallery),
            ),
            if (_hasPhoto)
              ListTile(
                leading: const Icon(Icons.delete_outline_rounded, color: AppColors.danger),
                title: const Text('Fotoğrafı kaldır', style: TextStyle(color: AppColors.danger)),
                onTap: () => Navigator.pop(context, _PhotoAction.remove),
              ),
            const SizedBox(height: Gap.sm),
          ],
        ),
      ),
    );
    if (!mounted || action == null) return;
    switch (action) {
      case _PhotoAction.camera:
        await _pick(ImageSource.camera);
      case _PhotoAction.gallery:
        await _pick(ImageSource.gallery);
      case _PhotoAction.remove:
        widget.onRemoved();
    }
  }

  Future<void> _pick(ImageSource source) async {
    if (!mounted) return;
    if (source == ImageSource.camera && _isIosSimulator) {
      _snack('Simülatörde kamera yok. Galeriden seçebilirsiniz.', galleryAction: true);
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
      final (message, settings, gallery) = switch (e.code) {
        'camera_access_denied' || 'camera_access_restricted' =>
          ('Kamera izni verilmedi. Ayarlardan izin verebilirsiniz.', true, false),
        'photo_access_denied' || 'photo_access_restricted' =>
          ('Fotoğraflara erişim izni verilmedi. Ayarlardan izin verebilirsiniz.', true, false),
        'no_available_camera' => ('Kamera kullanılamıyor. Galeriden seçebilirsiniz.', false, true),
        _ => ('Fotoğraf alınamadı. Tekrar deneyin.', false, false),
      };
      _snack(message, settingsAction: settings, galleryAction: gallery);
    } catch (_) {
      _snack('Fotoğraf alınamadı. Tekrar deneyin.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _snack(String message, {bool settingsAction = false, bool galleryAction = false}) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    SnackBarAction? action;
    if (settingsAction) {
      action = const SnackBarAction(label: 'Ayarlar', onPressed: Geolocator.openAppSettings);
    } else if (galleryAction) {
      action = SnackBarAction(label: 'Galeri', onPressed: () => _pick(ImageSource.gallery));
    }
    messenger.showSnackBar(SnackBar(content: Text(message), action: action));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final accent = AppColors.forType(widget.type);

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
      label: _hasPhoto ? 'Fotoğrafı değiştir' : 'Fotoğraf ekle',
      child: AspectRatio(
        aspectRatio: 16 / 10,
        child: Material(
          color: _hasPhoto ? scheme.surfaceContainerHigh : AppColors.softForType(widget.type, theme.brightness),
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Gap.radius),
            side: BorderSide(color: _hasPhoto ? scheme.outlineVariant : accent.withValues(alpha: 0.35)),
          ),
          child: InkWell(
            onTap: _busy ? null : _showOptions,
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
                      decoration: BoxDecoration(
                        color: scheme.surface.withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: scheme.outlineVariant),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.edit_rounded, size: 16, color: scheme.onSurface),
                          const SizedBox(width: 6),
                          Text('Değiştir', style: theme.textTheme.labelLarge),
                        ],
                      ),
                    ),
                  ),
                if (_busy)
                  ColoredBox(
                    color: scheme.surface.withValues(alpha: 0.6),
                    child: const Center(child: CircularProgressIndicator()),
                  ),
              ],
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
    final theme = Theme.of(context);
    final accent = AppColors.forType(type);
    return Padding(
      padding: const EdgeInsets.all(Gap.lg),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.add_a_photo_rounded, color: accent, size: 26),
          ),
          const SizedBox(height: Gap.md),
          Text('Fotoğraf ekle', style: theme.textTheme.titleMedium),
          const SizedBox(height: 2),
          Text(
            type == ItemType.found
                ? 'Sahibinin eşyasını tanımasını kolaylaştırır'
                : 'Bulanların eşyanızı tanımasını kolaylaştırır',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
