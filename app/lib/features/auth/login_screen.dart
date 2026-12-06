import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../data/repositories/auth_controller.dart';
import 'auth_widgets.dart';

/// Okul e-postası ve şifreyle giriş.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _passwordFocus = FocusNode();

  bool _loading = false;

  /// İlk gönderim denemesinden sonra alan hataları canlı gösterilir.
  bool _validated = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  List<String> get _fieldErrors => [
        AuthController.validateSchoolEmail(_email.text),
        AuthController.validatePassword(_password.text),
      ].nonNulls.toList();

  void _changed(String _) {
    if (_validated || _error != null) setState(() => _error = null);
  }

  Future<void> _submit() async {
    if (_loading) return;
    setState(() {
      _error = null;
      _validated = true;
    });
    if (_fieldErrors.isNotEmpty) return;
    FocusScope.of(context).unfocus();
    final auth = context.read<AuthController>();
    setState(() => _loading = true);
    try {
      await auth.signIn(email: _email.text, password: _password.text);
      TextInput.finishAutofillContext();
      // Başarılı girişte yönlendirici kullanıcıyı ana ekrana götürür.
    } on AuthFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final height = MediaQuery.sizeOf(context).height;
    return StatusBarStyle(
      child: Scaffold(
        backgroundColor: p.groupedBackground,
        body: AuthScrollBody(
          top: (height * 0.08).clamp(Gap.xl, 72.0),
          bottom: AuthSwitchLink(
            question: 'Hesabınız yok mu?',
            action: 'Kayıt olun',
            onPressed: () => context.push('/register'),
          ),
          child: AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const AuthHeader(),
                const SizedBox(height: Gap.xxl),
                AuthFieldGroup(
                  errors: _validated ? _fieldErrors : const [],
                  children: [
                    AuthTextField(
                      controller: _email,
                      placeholder: 'Okul e-postası',
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.email, AutofillHints.username],
                      onChanged: _changed,
                      onSubmitted: (_) => _passwordFocus.requestFocus(),
                    ),
                    PasswordField(
                      controller: _password,
                      focusNode: _passwordFocus,
                      placeholder: 'Şifre',
                      onChanged: _changed,
                      onSubmitted: (_) => _submit(),
                    ),
                  ],
                ),
                if (_error != null) FormErrorText(_error!),
                const SizedBox(height: Gap.xl),
                LoadingFilledButton(label: 'Giriş yap', loading: _loading, onPressed: _submit),
                const SizedBox(height: Gap.xs),
                Center(
                  child: TextButton(
                    onPressed: _loading ? null : () => context.push('/forgot-password'),
                    child: const Text('Şifremi unuttum'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
