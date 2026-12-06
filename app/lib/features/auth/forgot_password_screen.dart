import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_icons.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/ios_page.dart';
import '../../data/repositories/auth_controller.dart';
import 'auth_widgets.dart';

/// Şifre sıfırlama bağlantısı gönderme.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _email = TextEditingController();

  bool _loading = false;
  bool _validated = false;
  String? _error;

  /// Bağlantının gönderildiği adres; `null` ise form gösterilir.
  String? _sentTo;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  String? get _emailError => AuthController.validateSchoolEmail(_email.text);

  void _changed(String _) {
    if (_validated || _error != null) setState(() => _error = null);
  }

  Future<void> _submit() async {
    if (_loading) return;
    setState(() {
      _error = null;
      _validated = true;
    });
    if (_emailError != null) return;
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
    final sentTo = _sentTo;
    return InlinePage(
      title: 'Şifremi unuttum',
      body: AnimatedSwitcher(
        duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 220),
        child: sentTo == null ? _buildForm(context) : _buildSent(context, sentTo),
      ),
    );
  }

  Widget _buildForm(BuildContext context) {
    final error = _validated ? _emailError : null;
    return AuthScrollBody(
      key: const ValueKey('form'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AuthHeader(
            logoSize: 64,
            subtitle: 'Okul e-postanızı girin; şifre sıfırlama bağlantısını gönderelim.',
          ),
          const SizedBox(height: Gap.xxl),
          AuthFieldGroup(
            errors: [?error, ?_error],
            children: [
              AuthTextField(
                controller: _email,
                placeholder: 'Okul e-postası',
                autofocus: true,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.send,
                autofillHints: const [AutofillHints.email],
                onChanged: _changed,
                onSubmitted: (_) => _submit(),
              ),
            ],
          ),
          const SizedBox(height: Gap.xl),
          LoadingFilledButton(label: 'Bağlantı gönder', loading: _loading, onPressed: _submit),
        ],
      ),
    );
  }

  Widget _buildSent(BuildContext context, String email) {
    return SafeArea(
      key: const ValueKey('sent'),
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.only(top: Gap.xxl),
          child: EmptyState(
            icon: AppIcons.mail,
            title: 'E-postanızı kontrol edin',
            message: '$email adresine bir sıfırlama bağlantısı gönderdik. '
                'Birkaç dakika içinde gelmezse gereksiz klasörüne de bakın.',
            action: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FilledButton(onPressed: _backToLogin, child: const Text('Girişe dön')),
                  const SizedBox(height: Gap.xs),
                  TextButton(
                    onPressed: () => setState(() {
                      _sentTo = null;
                      _validated = false;
                    }),
                    child: const Text('Başka bir adres deneyin'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
