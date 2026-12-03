import 'dart:typed_data';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/local/local_photo_store.dart';
import '../../data/models/category.dart';
import '../../data/models/item.dart';
import '../../data/remote/photo_service.dart';
import '../theme/app_theme.dart';
import 'glyph_icon.dart';

/// İlan fotoğrafı. Sırasıyla dener: cihazdaki dosya → Cloud Storage adresi →
/// Firestore satır içi fotoğraf. Fotoğraf yoksa kategori ikonu gösterilir.
class ItemPhoto extends StatelessWidget {
  const ItemPhoto({
    super.key,
    required this.item,
    this.size,
    this.borderRadius = Gap.radiusSm,
    this.fit = BoxFit.cover,
    this.iconSize,
  });

  final Item item;

  /// Kare boyut; `null` ise ebeveyni doldurur.
  final double? size;
  final double borderRadius;
  final BoxFit fit;
  final double? iconSize;

  @override
  Widget build(BuildContext context) {
    final store = context.read<LocalPhotoStore>();
    Widget child;
    if (store.exists(item.localPhotoPath)) {
      child = Image.file(store.resolve(item.localPhotoPath!), fit: fit,
          errorBuilder: (_, _, _) => _placeholder(context));
    } else if (item.photoUrl != null && item.photoUrl!.startsWith('http')) {
      child = CachedNetworkImage(
        imageUrl: item.photoUrl!,
        fit: fit,
        placeholder: (_, _) => _placeholder(context, loading: true),
        errorWidget: (_, _, _) => _placeholder(context),
      );
    } else if (item.photoUrl != null && item.photoUrl!.startsWith('firestore://')) {
      child = _InlinePhoto(ref: item.photoUrl!, fit: fit, placeholder: _placeholder(context, loading: true),
          fallback: _placeholder(context));
    } else {
      child = _placeholder(context);
    }
    final clipped = ClipRRect(borderRadius: BorderRadius.circular(borderRadius), child: child);
    if (size == null) return clipped;
    return SizedBox.square(dimension: size, child: clipped);
  }

  Widget _placeholder(BuildContext context, {bool loading = false}) {
    // Fotoğrafsız ilan: nötr zemin üzerinde eşyanın ikonu (renk yalnızca etikette).
    final p = AppPalette.of(context);
    return Container(
      color: p.isDark ? const Color(0xFF2C2C2E) : const Color(0xFFF2F2F7),
      alignment: Alignment.center,
      child: GlyphIcon(
        Category.glyphForItem(item),
        size: iconSize ?? (size != null ? size! * 0.4 : 44),
        color: p.tertiaryLabel.withValues(alpha: loading ? 0.5 : 1),
      ),
    );
  }
}

class _InlinePhoto extends StatefulWidget {
  const _InlinePhoto({required this.ref, required this.fit, required this.placeholder, required this.fallback});
  final String ref;
  final BoxFit fit;
  final Widget placeholder;
  final Widget fallback;

  @override
  State<_InlinePhoto> createState() => _InlinePhotoState();
}

class _InlinePhotoState extends State<_InlinePhoto> {
  static final Map<String, Uint8List> _memory = {};
  late Future<Uint8List?> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  @override
  void didUpdateWidget(covariant _InlinePhoto oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.ref != widget.ref) _future = _load();
  }

  Future<Uint8List?> _load() async {
    final cached = _memory[widget.ref];
    if (cached != null) return cached;
    final store = context.read<LocalPhotoStore>();
    final service = context.read<PhotoService>();
    final file = store.cacheFileFor(widget.ref);
    if (await file.exists()) {
      final bytes = await file.readAsBytes();
      _memory[widget.ref] = bytes;
      return bytes;
    }
    final bytes = await service.loadInline(widget.ref);
    if (bytes != null) {
      _memory[widget.ref] = bytes;
      await file.writeAsBytes(bytes, flush: true);
    }
    return bytes;
  }

  @override
  Widget build(BuildContext context) {
    final cached = _memory[widget.ref];
    if (cached != null) return Image.memory(cached, fit: widget.fit, gaplessPlayback: true);
    return FutureBuilder<Uint8List?>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) return widget.placeholder;
        final data = snap.data;
        if (data == null) return widget.fallback;
        return Image.memory(data, fit: widget.fit, gaplessPlayback: true);
      },
    );
  }
}
