import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoActivityIndicator, CupertinoAlertDialog, CupertinoDialogAction, CupertinoTextField, showCupertinoDialog;
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/ios_dialogs.dart';
import '../../../data/repositories/report_repository.dart';

/// "Şikâyet edin" akışı: iOS eylem sayfasında neden, ardından isteğe bağlı
/// not penceresi. Gönderim başarılıysa `true` döner; hata pencerede kalır.
class ReportFlow {
  ReportFlow._();

  static Future<bool> start(
    BuildContext context, {
    required Future<void> Function(ReportReason reason, String note) onSubmit,
  }) async {
    final reason = await showIosActionSheet<ReportReason>(
      context,
      title: 'Şikâyet nedeni',
      message: 'Şikâyetler incelenir. Kimliğiniz ilan sahibiyle paylaşılmaz.',
      actions: [for (final r in ReportReason.values) SheetAction(label: r.label, value: r)],
    );
    if (reason == null || !context.mounted) return false;
    final sent = await showCupertinoDialog<bool>(
      context: context,
      builder: (_) => ReportNoteDialog(reason: reason, onSubmit: onSubmit),
    );
    return sent ?? false;
  }
}

/// Not penceresi: "Diğer" seçildiyse açıklama zorunludur.
class ReportNoteDialog extends StatefulWidget {
  const ReportNoteDialog({super.key, required this.reason, required this.onSubmit});

  final ReportReason reason;
  final Future<void> Function(ReportReason reason, String note) onSubmit;

  @override
  State<ReportNoteDialog> createState() => _ReportNoteDialogState();
}

class _ReportNoteDialogState extends State<ReportNoteDialog> {
  final _note = TextEditingController();
  bool _sending = false;
  String? _error;

  bool get _required => widget.reason == ReportReason.other;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_sending) return;
    final note = _note.text.trim();
    if (_required && note.isEmpty) {
      setState(() => _error = '"Diğer" için kısa bir açıklama yazın.');
      return;
    }
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await widget.onSubmit(widget.reason, note);
      if (mounted) Navigator.of(context).pop(true);
    } on ReportException catch (e) {
      if (mounted) {
        setState(() {
          _sending = false;
          _error = e.message;
        });
      }
    } catch (e) {
      debugPrint('Şikâyet gönderilemedi: $e');
      if (mounted) {
        setState(() {
          _sending = false;
          _error = 'Şikâyet gönderilemedi. İnternet bağlantınızı kontrol edip tekrar deneyin.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return CupertinoAlertDialog(
      title: Text(widget.reason.label),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(_required ? 'Sorunu kısaca açıklayın.' : 'İsterseniz kısa bir not ekleyin.'),
          const SizedBox(height: Gap.md),
          CupertinoTextField(
            controller: _note,
            enabled: !_sending,
            autofocus: true,
            minLines: 2,
            maxLines: 4,
            maxLength: ReportRepository.noteMax,
            textCapitalization: TextCapitalization.sentences,
            placeholder: _required ? 'Açıklama' : 'Not (isteğe bağlı)',
            style: AppText.subheadline.copyWith(color: p.label),
            placeholderStyle: AppText.subheadline.copyWith(color: p.placeholder),
            decoration: BoxDecoration(
              color: p.cell,
              border: Border.all(color: p.separator, width: 0.5),
              borderRadius: BorderRadius.circular(Gap.radiusSm),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: Gap.sm),
            Text(_error!, style: AppText.footnote.copyWith(color: p.danger)),
          ],
        ],
      ),
      actions: [
        CupertinoDialogAction(
          onPressed: _sending ? null : () => Navigator.of(context).pop(false),
          child: const Text('Vazgeç'),
        ),
        CupertinoDialogAction(
          isDefaultAction: true,
          onPressed: _sending ? null : _send,
          child: _sending ? const CupertinoActivityIndicator() : const Text('Gönder'),
        ),
      ],
    );
  }
}
