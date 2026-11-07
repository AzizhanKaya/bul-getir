import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../data/repositories/auth_controller.dart';
import 'auth_widgets.dart';

/// Şifre sıfırlama bağlantısı gönderme.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();

  bool _loading = false;
  String? _error;

  /// Bağlantının gönderildiği adres; `null` ise form gösterilir.
  String? _sentTo;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_loading) return;
    setState(() => _error = null);
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final auth = context.read<AuthController>();
    setState(() => _loading = true);
    try {
      await auth.sendPasswordReset(_email.text);
      if (mounted) setState(() => _sentTo = _email.text.trim());
    } on AuthFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _backToLogin() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Şifremi unuttum')),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(Gap.lg, Gap.lg, Gap.lg, Gap.lg),
          child: _sentTo == null ? _buildForm(context) : _buildSent(context, _sentTo!),
        ),
      ),
    );
  }

  Widget _buildForm(BuildContext context) {
    final theme = Theme.of(context);
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _RoundIcon(icon: Icons.lock_reset_rounded, color: theme.colorScheme.primary),
          const SizedBox(height: Gap.lg),
          Text('Şifreni sıfırla', style: theme.textTheme.headlineSmall),
          const SizedBox(height: Gap.xs),
          Text(
            'Okul e-postanı yaz, şifre sıfırlama bağlantısını gönderelim.',
            style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: Gap.xl),
          TextFormField(
            controller: _email,
            autofocus: true,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.send,
            autocorrect: false,
            enableSuggestions: false,
            autofillHints: const [AutofillHints.email],
            validator: AuthController.validateSchoolEmail,
            onFieldSubmitted: (_) => _submit(),
            decoration: const InputDecoration(
              labelText: 'Okul e-postası',
              hintText: 'ad.soyad@ogr.iuc.edu.tr',
              prefixIcon: Icon(Icons.alternate_email_rounded),
            ),
          ),
          const SizedBox(height: Gap.lg),
          if (_error != null) ...[
            FormErrorBox(_error!),
            const SizedBox(height: Gap.md),
          ],
          LoadingFilledButton(label: 'Bağlantı gönder', loading: _loading, onPressed: _submit),
        ],
      ),
    );
  }

  Widget _buildSent(BuildContext context, String email) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _RoundIcon(icon: Icons.mark_email_read_rounded, color: AppColors.resolved),
        const SizedBox(height: Gap.lg),
        Text('E-postanı kontrol et', style: theme.textTheme.headlineSmall),
        const SizedBox(height: Gap.sm),
        Text.rich(
          TextSpan(children: [
            TextSpan(text: email, style: const TextStyle(fontWeight: FontWeight.w700)),
            const TextSpan(text: ' adresine bir sıfırlama bağlantısı gönderdik. Gelmediyse spam klasörüne de bak.'),
          ]),
          style: theme.textTheme.bodyMedium?.copyWith(color: muted),
        ),
        const SizedBox(height: Gap.xl),
        FilledButton(onPressed: _backToLogin, child: const Text('Girişe dön')),
        const SizedBox(height: Gap.sm),
        TextButton(
          onPressed: () => setState(() => _sentTo = null),
          style: TextButton.styleFrom(minimumSize: const Size(44, 48)),
          child: const Text('Başka bir adres dene'),
        ),
      ],
    );
  }
}

class _RoundIcon extends StatelessWidget {
  const _RoundIcon({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(color: color.withValues(alpha: 0.12), shape: BoxShape.circle),
        child: Icon(icon, color: color, size: 28),
      ),
    );
  }
}
