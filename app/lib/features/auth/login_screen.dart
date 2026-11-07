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
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _passwordFocus = FocusNode();

  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _passwordFocus.dispose();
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
    final theme = Theme.of(context);
    return Scaffold(
      body: CustomScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          const SliverToBoxAdapter(child: AuthHeader()),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(Gap.lg, Gap.xl, Gap.lg, 0),
            sliver: SliverToBoxAdapter(
              child: AutofillGroup(
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('Giriş yap', style: theme.textTheme.headlineSmall),
                      const SizedBox(height: Gap.xs),
                      Text(
                        'Okul e-postanla devam et.',
                        style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                      ),
                      const SizedBox(height: Gap.xl),
                      TextFormField(
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        autocorrect: false,
                        enableSuggestions: false,
                        autofillHints: const [AutofillHints.email, AutofillHints.username],
                        validator: AuthController.validateSchoolEmail,
                        onFieldSubmitted: (_) => _passwordFocus.requestFocus(),
                        decoration: const InputDecoration(
                          labelText: 'Okul e-postası',
                          hintText: 'ad.soyad@ogr.iuc.edu.tr',
                          prefixIcon: Icon(Icons.alternate_email_rounded),
                        ),
                      ),
                      const SizedBox(height: Gap.md),
                      PasswordField(
                        controller: _password,
                        focusNode: _passwordFocus,
                        label: 'Şifre',
                        validator: AuthController.validatePassword,
                        onSubmitted: (_) => _submit(),
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: _loading ? null : () => context.push('/forgot-password'),
                          style: TextButton.styleFrom(minimumSize: const Size(44, 44)),
                          child: const Text('Şifremi unuttum'),
                        ),
                      ),
                      if (_error != null) ...[
                        FormErrorBox(_error!),
                        const SizedBox(height: Gap.md),
                      ] else
                        const SizedBox(height: Gap.xs),
                      LoadingFilledButton(label: 'Giriş yap', loading: _loading, onPressed: _submit),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SliverFillRemaining(
            hasScrollBody: false,
            child: SafeArea(
              top: false,
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(Gap.lg, Gap.xl, Gap.lg, Gap.md),
                  child: AuthSwitchLink(
                    question: 'Hesabın yok mu?',
                    action: 'Kayıt ol',
                    onPressed: () => context.push('/register'),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
