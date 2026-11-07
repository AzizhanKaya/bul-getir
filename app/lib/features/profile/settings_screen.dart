import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/config/app_config.dart';
import '../../core/theme/app_theme.dart';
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

class _SettingsScreenState extends State<SettingsScreen> {
  bool _signingOut = false;

  Future<void> _editName() async {
    final auth = context.read<AuthController>();
    final messenger = ScaffoldMessenger.of(context);
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _EditNameDialog(auth: auth, initial: auth.user?.name ?? ''),
    );
    if (saved == true) messenger.showSnackBar(const SnackBar(content: Text('Adın güncellendi')));
  }

  Future<void> _copyGithub() async {
    final messenger = ScaffoldMessenger.of(context);
    var message = 'GitHub bağlantısı kopyalandı';
    try {
      await Clipboard.setData(const ClipboardData(text: SettingsScreen.githubUrl));
    } catch (_) {
      message = 'Kopyalanamadı: ${SettingsScreen.githubUrl}';
    }
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _signOut() async {
    final auth = context.read<AuthController>();
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Çıkış yapılsın mı?'),
        content: const Text(
          'Taslakların ve henüz gönderilmemiş değişikliklerin bu cihazdan silinir.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Vazgeç')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: const Text('Çıkış yap'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _signingOut = true);
    try {
      await auth.signOut();
      // Yönlendirici giriş ekranına geçirir.
    } catch (e) {
      messenger.showSnackBar(const SnackBar(content: Text('Çıkış yapılamadı. Tekrar dene.')));
    } finally {
      if (mounted) setState(() => _signingOut = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final settings = context.watch<SettingsController>();
    final auth = context.watch<AuthController>();
    final user = auth.user;

    return Scaffold(
      appBar: AppBar(title: const Text('Ayarlar')),
      body: ListView(
        padding: EdgeInsets.fromLTRB(Gap.lg, Gap.xs, Gap.lg, Gap.xl + MediaQuery.paddingOf(context).bottom),
        children: [
          const GroupHeader('Görünüm', first: true),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<ThemeMode>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: ThemeMode.system, icon: Icon(Icons.brightness_auto_rounded), label: Text('Sistem')),
                ButtonSegment(value: ThemeMode.light, icon: Icon(Icons.light_mode_rounded), label: Text('Açık')),
                ButtonSegment(value: ThemeMode.dark, icon: Icon(Icons.dark_mode_rounded), label: Text('Koyu')),
              ],
              selected: {settings.themeMode},
              onSelectionChanged: (s) => settings.setThemeMode(s.first),
            ),
          ),
          const GroupHeader('Bildirimler'),
          ProfileGroup(children: [
            SwitchListTile(
              value: settings.notifyMatches,
              onChanged: settings.setNotifyMatches,
              secondary: const TileIcon(Icons.join_inner_rounded),
              title: const Text('Eşleşme bildirimleri'),
              subtitle: const Text('Benzer bir ilan eklenince haber ver'),
            ),
            SwitchListTile(
              value: settings.notifyMessages,
              onChanged: settings.setNotifyMessages,
              secondary: const TileIcon(Icons.chat_bubble_outline_rounded),
              title: const Text('Mesaj bildirimleri'),
              subtitle: const Text('Yeni mesaj gelince haber ver'),
            ),
          ]),
          const GroupHeader('Hesap'),
          ProfileGroup(children: [
            ProfileTile(
              icon: Icons.person_outline_rounded,
              title: 'Ad soyad',
              subtitle: (user?.name.isNotEmpty ?? false) ? user!.name : 'Eklenmedi',
              trailing: Icon(Icons.edit_outlined, size: 20, color: theme.colorScheme.onSurfaceVariant),
              showChevron: false,
              onTap: user == null ? null : _editName,
            ),
            ProfileTile(
              icon: Icons.alternate_email_rounded,
              title: 'Okul e-postası',
              subtitle: user?.email ?? '',
              showChevron: false,
            ),
          ]),
          if (user != null && !auth.emailVerified) ...[
            const SizedBox(height: Gap.sm),
            const _Hint(
              icon: Icons.mark_email_unread_outlined,
              text: 'E-posta adresin henüz doğrulanmadı. Kayıtta gönderdiğimiz bağlantıya dokunarak doğrulayabilirsin.',
            ),
          ],
          const GroupHeader('Hakkında'),
          ProfileGroup(children: [
            const ProfileTile(
              icon: Icons.travel_explore_rounded,
              title: AppConfig.appName,
              subtitle: 'Sürüm ${SettingsScreen.appVersion} · ${AppConfig.appTagline}',
              showChevron: false,
            ),
            const ProfileTile(
              icon: Icons.school_outlined,
              title: 'Ders',
              subtitle: SettingsScreen.course,
              showChevron: false,
            ),
            ProfileTile(
              icon: Icons.code_rounded,
              title: 'GitHub',
              subtitle: SettingsScreen.githubUrl.replaceFirst('https://', ''),
              trailing: Icon(Icons.copy_rounded, size: 20, color: theme.colorScheme.onSurfaceVariant),
              showChevron: false,
              onTap: _copyGithub,
            ),
          ]),
          const SizedBox(height: Gap.xl),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _signingOut ? null : _signOut,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.danger,
                side: BorderSide(color: AppColors.danger.withValues(alpha: 0.5)),
              ),
              icon: _signingOut
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.danger),
                    )
                  : const Icon(Icons.logout_rounded),
              label: const Text('Çıkış yap'),
            ),
          ),
        ],
      ),
    );
  }
}

class _Hint extends StatelessWidget {
  const _Hint({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.all(Gap.md),
      decoration: BoxDecoration(
        color: scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(Gap.radius),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: scheme.onSecondaryContainer),
          const SizedBox(width: Gap.md),
          Expanded(
            child: Text(text, style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSecondaryContainer)),
          ),
        ],
      ),
    );
  }
}

/// Ad soyad düzenleme penceresi; kaydı kendisi yapar ve başarıda `true` döner.
class _EditNameDialog extends StatefulWidget {
  const _EditNameDialog({required this.auth, required this.initial});

  final AuthController auth;
  final String initial;

  @override
  State<_EditNameDialog> createState() => _EditNameDialogState();
}

class _EditNameDialogState extends State<_EditNameDialog> {
  late final _controller = TextEditingController(text: widget.initial);
  final _formKey = GlobalKey<FormState>();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _error = null);
    if (!_formKey.currentState!.validate()) return;
    final name = _controller.text.trim();
    if (name == widget.initial.trim()) {
      Navigator.pop(context, false);
      return;
    }
    setState(() => _saving = true);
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
    return AlertDialog(
      title: const Text('Ad soyad'),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _controller,
          autofocus: true,
          enabled: !_saving,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.name],
          onFieldSubmitted: (_) => _save(),
          validator: (v) {
            final t = v?.trim() ?? '';
            if (t.isEmpty) return 'Ad soyad gerekli';
            if (t.length < 3) return 'Adını ve soyadını yaz';
            return null;
          },
          decoration: InputDecoration(hintText: 'Ad Soyad', errorText: _error, errorMaxLines: 3),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context, false),
          child: const Text('Vazgeç'),
        ),
        TextButton(
          onPressed: _saving ? null : _save,
          child: _saving
              ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('Kaydet'),
        ),
      ],
    );
  }
}
