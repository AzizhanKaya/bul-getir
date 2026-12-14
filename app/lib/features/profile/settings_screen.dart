import 'package:cupertino_ui/cupertino_ui.dart'
    show
        CupertinoActivityIndicator,
        CupertinoAlertDialog,
        CupertinoDialogAction,
        CupertinoSlidingSegmentedControl,
        CupertinoSwitch,
        CupertinoTextField,
        OverlayVisibilityMode,
        showCupertinoDialog;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/config/app_config.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_icons.dart';
import '../../core/widgets/grouped.dart';
import '../../core/widgets/ios_dialogs.dart';
import '../../core/widgets/ios_page.dart';
import '../../data/repositories/auth_controller.dart';
import '../../data/repositories/settings_controller.dart';
import 'profile_widgets.dart';

/// Görünüm, bildirim, hesap ayarları ve çıkış.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  static const appVersion = '1.0.0';
  static const course = 'Mobile Programming · 2026–2027 Güz';
  static const githubUrl = 'https://github.com/AzizhanKaya/bul-getir';

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

/// Alt açıklamalı bölümlerde açıklama gruba yakın durur.
const _withFooter = EdgeInsets.fromLTRB(Gap.page, 0, Gap.page, 6);

class _SettingsScreenState extends State<SettingsScreen> {
  bool _signingOut = false;

  Future<void> _editName() async {
    final auth = context.read<AuthController>();
    final messenger = ScaffoldMessenger.of(context);
    final saved = await showCupertinoDialog<bool>(
      context: context,
      builder: (_) => _EditNameDialog(auth: auth, initial: auth.user?.name ?? ''),
    );
    if (saved == true) messenger.showSnackBar(const SnackBar(content: Text('Adınız güncellendi')));
  }

  Future<void> _copyGithub() async {
    final messenger = ScaffoldMessenger.of(context);
    var message = 'GitHub bağlantısı kopyalandı';
    try {
      await Clipboard.setData(const ClipboardData(text: SettingsScreen.githubUrl));
    } catch (_) {
      message = 'Bağlantı kopyalanamadı: ${SettingsScreen.githubUrl}';
    }
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _signOut() async {
    final auth = context.read<AuthController>();
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showIosConfirm(
      context,
      title: 'Çıkış yapılsın mı?',
      message: 'Taslaklarınız ve henüz gönderilmemiş değişiklikleriniz bu cihazdan silinir.',
      confirmLabel: 'Çıkış yap',
      destructive: true,
    );
    if (!ok || !mounted) return;
    setState(() => _signingOut = true);
    try {
      await auth.signOut();
      // Yönlendirici giriş ekranına geçirir.
    } catch (e) {
      messenger.showSnackBar(const SnackBar(content: Text('Çıkış yapılamadı. Lütfen tekrar deneyin.')));
    } finally {
      if (mounted) setState(() => _signingOut = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final settings = context.watch<SettingsController>();
    final auth = context.watch<AuthController>();
    final user = auth.user;
    final name = user?.name.trim() ?? '';

    Widget toggle(bool value, ValueChanged<bool> onChanged) =>
        CupertinoSwitch(value: value, onChanged: onChanged, activeTrackColor: p.toggleOn);

    return InlinePage(
      title: 'Ayarlar',
      body: ListView(
        padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom + Gap.xxl),
        children: [
          GroupedSection(
            header: 'Görünüm',
            children: [
              Padding(
                padding: const EdgeInsets.all(Gap.md),
                child: SizedBox(
                  width: double.infinity,
                  child: CupertinoSlidingSegmentedControl<ThemeMode>(
                    groupValue: settings.themeMode,
                    onValueChanged: (m) {
                      if (m != null) settings.setThemeMode(m);
                    },
                    children: const {
                      ThemeMode.system: _Segment('Sistem'),
                      ThemeMode.light: _Segment('Açık'),
                      ThemeMode.dark: _Segment('Koyu'),
                    },
                  ),
                ),
              ),
            ],
          ),
          GroupedSection(
            header: 'Bildirimler',
            footer: 'Benzer bir ilan eklendiğinde ya da yeni bir mesaj geldiğinde bildirim alırsınız.',
            margin: _withFooter,
            children: [
              MergeSemantics(
                child: GroupedTile(
                  leading: TileIcon.icon(AppIcons.match, color: const Color(0xFF5856D6)),
                  title: 'Eşleşme bildirimleri',
                  trailing: toggle(settings.notifyMatches, settings.setNotifyMatches),
                ),
              ),
              MergeSemantics(
                child: GroupedTile(
                  leading: TileIcon.icon(AppIcons.chatFill, color: const Color(0xFF34C759)),
                  title: 'Mesaj bildirimleri',
                  trailing: toggle(settings.notifyMessages, settings.setNotifyMessages),
                ),
              ),
            ],
          ),
          GroupedSection(
            header: 'Hesap',
            footer: user != null && !auth.emailVerified
                ? 'E-posta adresiniz henüz doğrulanmadı. Kayıtta gönderdiğimiz bağlantıya dokunarak doğrulayabilirsiniz.'
                : null,
            margin: user != null && !auth.emailVerified ? _withFooter : null,
            children: [
              GroupedTile(
                leading: TileIcon.icon(AppIcons.person, color: const Color(0xFF8E8E93)),
                title: 'Ad soyad',
                subtitle: name.isEmpty ? 'Eklenmedi' : name,
                onTap: user == null ? null : _editName,
              ),
              GroupedTile(
                leading: TileIcon.icon(AppIcons.mail, color: const Color(0xFF2563EB)),
                title: 'Okul e-postası',
                subtitle: user?.email ?? '',
              ),
            ],
          ),
          GroupedSection(
            header: 'Hakkında',
            footer: '${AppConfig.appName} · ${AppConfig.appTagline}',
            margin: _withFooter,
            children: [
              GroupedTile(
                leading: TileIcon.icon(AppIcons.info, color: const Color(0xFF8E8E93)),
                title: 'Sürüm',
                value: SettingsScreen.appVersion,
              ),
              GroupedTile(
                leading: TileIcon.icon(AppIcons.course, color: const Color(0xFFFF9500)),
                title: 'Ders',
                subtitle: SettingsScreen.course,
              ),
              GroupedTile(
                leading: TileIcon.icon(AppIcons.code, color: const Color(0xFF636366)),
                title: 'GitHub',
                subtitle: SettingsScreen.githubUrl.replaceFirst('https://', ''),
                trailing: Icon(AppIcons.copy, size: 18, color: p.tertiaryLabel, semanticLabel: 'Kopyala'),
                onTap: _copyGithub,
              ),
            ],
          ),
          const SizedBox(height: Gap.xl),
          GroupedSection(
            children: [
              CenteredActionTile(
                label: 'Çıkış yap',
                destructive: true,
                loading: _signingOut,
                onTap: _signOut,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment(this.label);
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Gap.xs, vertical: 6),
      child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
    );
  }
}

/// Ad soyad düzenleme penceresi (iOS uyarı penceresinde metin alanı); kaydı
/// kendisi yapar ve başarıda `true` döner.
class _EditNameDialog extends StatefulWidget {
  const _EditNameDialog({required this.auth, required this.initial});

  final AuthController auth;
  final String initial;

  @override
  State<_EditNameDialog> createState() => _EditNameDialogState();
}

class _EditNameDialogState extends State<_EditNameDialog> {
  late final _controller = TextEditingController(text: widget.initial);
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final invalid = AuthController.validateName(_controller.text);
    if (invalid != null) {
      setState(() => _error = invalid);
      return;
    }
    final name = _controller.text.trim();
    if (name == widget.initial.trim()) {
      Navigator.pop(context, false);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.auth.updateName(name);
      if (mounted) Navigator.pop(context, true);
    } on AuthFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return CupertinoAlertDialog(
      title: const Text('Ad soyad'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Adınız ilanlarınızda ve mesajlarda görünür.'),
          const SizedBox(height: Gap.md),
          CupertinoTextField(
            controller: _controller,
            autofocus: true,
            enabled: !_saving,
            placeholder: 'Ad soyad',
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.name],
            clearButtonMode: OverlayVisibilityMode.editing,
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
            onSubmitted: (_) => _save(),
          ),
          if (_error != null) ...[
            const SizedBox(height: Gap.sm),
            Semantics(
              liveRegion: true,
              child: Text(_error!, style: AppText.footnote.copyWith(color: p.danger)),
            ),
          ],
        ],
      ),
      actions: [
        CupertinoDialogAction(
          onPressed: _saving ? null : () => Navigator.pop(context, false),
          child: const Text('Vazgeç'),
        ),
        CupertinoDialogAction(
          isDefaultAction: true,
          onPressed: _saving ? null : _save,
          child: _saving ? const CupertinoActivityIndicator() : const Text('Kaydet'),
        ),
      ],
    );
  }
}
