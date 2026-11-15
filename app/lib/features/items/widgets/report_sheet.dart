import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/repositories/report_repository.dart';

/// "Şikâyet et" alt sayfası: neden + isteğe bağlı not. Gönderim başarılıysa
/// `true` ile kapanır; hata sayfanın içinde gösterilir.
class ReportSheet extends StatefulWidget {
  const ReportSheet({super.key, required this.onSubmit});

  final Future<void> Function(ReportReason reason, String note) onSubmit;

  static Future<bool?> show(
    BuildContext context, {
    required Future<void> Function(ReportReason reason, String note) onSubmit,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => ReportSheet(onSubmit: onSubmit),
    );
  }

  @override
  State<ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends State<ReportSheet> {
  final _note = TextEditingController();
  ReportReason? _reason;
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final reason = _reason;
    if (reason == null || _sending) return;
    final note = _note.text.trim();
    if (reason == ReportReason.other && note.isEmpty) {
      setState(() => _error = '"Diğer" için kısa bir açıklama yazın.');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await widget.onSubmit(reason, note);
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
          _error = 'Şikâyet gönderilemedi. Tekrar deneyin.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(Gap.lg, 0, Gap.lg, Gap.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('İlanı şikâyet et', style: theme.textTheme.titleLarge),
              const SizedBox(height: Gap.xs),
              Text(
                'Şikâyetler incelenir. Kimliğiniz ilan sahibiyle paylaşılmaz.',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: Gap.sm),
              RadioGroup<ReportReason>(
                groupValue: _reason,
                onChanged: (r) {
                  if (_sending) return;
                  setState(() {
                    _reason = r;
                    _error = null;
                  });
                },
                child: Column(
                  children: [
                    for (final r in ReportReason.values)
                      RadioListTile<ReportReason>(
                        value: r,
                        title: Text(r.label),
                        contentPadding: EdgeInsets.zero,
                      ),
                  ],
                ),
              ),
              const SizedBox(height: Gap.sm),
              TextField(
                controller: _note,
                enabled: !_sending,
                minLines: 2,
                maxLines: 4,
                maxLength: ReportRepository.noteMax,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: _reason == ReportReason.other ? 'Açıklama' : 'Not (isteğe bağlı)',
                  hintText: 'Kısaca açıklayın',
                  alignLabelWithHint: true,
                ),
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: Gap.sm),
                  child: Row(
                    children: [
                      Icon(Icons.error_outline_rounded, size: 18, color: scheme.error),
                      const SizedBox(width: Gap.sm),
                      Expanded(
                        child: Text(_error!, style: theme.textTheme.bodyMedium?.copyWith(color: scheme.error)),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: Gap.sm),
              FilledButton(
                onPressed: _reason == null || _sending ? null : _send,
                child: _sending
                    ? SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2.4, color: scheme.onPrimary),
                      )
                    : const Text('Gönder'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
