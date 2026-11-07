import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../data/repositories/auth_controller.dart';
import 'auth_widgets.dart';

/// Okul e-postasıyla hesap açma.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  /// Ad soyad doğrulaması.
  static String? validateName(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Ad soyad gerekli';
    if (v.length < 3) return 'Adını ve soyadını yaz';
    return null;
  }

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _password2 = TextEditingController();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();
  final _password2Focus = FocusNode();

  bool _consent = false;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _password2.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    _password2Focus.dispose();
    super.dispose();
  }

  String? _validateRepeat(String? value) {
    if ((value ?? '').isEmpty) return 'Şifreyi tekrar yaz';
    if (value != _password.text) return 'Şifreler eşleşmiyor';
    return null;
  }

  Future<void> _submit() async {
    if (_loading) return;
    setState(() => _error = null);
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final auth = context.read<AuthController>();
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _loading = true);
    try {
      await auth.register(name: _name.text, email: _email.text, password: _password.text);
      TextInput.finishAutofillContext();
      messenger.showSnackBar(const SnackBar(
        content: Text('Hoş geldin! Doğrulama bağlantısını e-postana gönderdik.'),
      ));
      // Kayıt sonrası yönlendirici kullanıcıyı ana ekrana götürür.
    } on AuthFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _toLogin() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return Scaffold(
      appBar: AppBar(title: const Text('Kayıt ol')),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(Gap.lg, Gap.sm, Gap.lg, Gap.lg),
          child: AutofillGroup(
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'İlan açmak ve mesajlaşmak için okul e-postanla hesap oluştur.',
                    style: theme.textTheme.bodyMedium?.copyWith(color: muted),
                  ),
                  const SizedBox(height: Gap.xl),
                  TextFormField(
                    controller: _name,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.name],
                    validator: RegisterScreen.validateName,
                    onFieldSubmitted: (_) => _emailFocus.requestFocus(),
                    decoration: const InputDecoration(
                      labelText: 'Ad soyad',
                      prefixIcon: Icon(Icons.person_outline_rounded),
                    ),
                  ),
                  const SizedBox(height: Gap.md),
                  TextFormField(
                    controller: _email,
                    focusNode: _emailFocus,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    autocorrect: false,
                    enableSuggestions: false,
                    autofillHints: const [AutofillHints.email, AutofillHints.newUsername],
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
                    helperText: 'En az 6 karakter',
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.newPassword],
                    validator: AuthController.validatePassword,
                    onSubmitted: (_) => _password2Focus.requestFocus(),
                  ),
                  const SizedBox(height: Gap.md),
                  PasswordField(
                    controller: _password2,
                    focusNode: _password2Focus,
                    label: 'Şifre tekrar',
                    autofillHints: const [AutofillHints.newPassword],
                    validator: _validateRepeat,
                    onSubmitted: (_) => _submit(),
                  ),
                  const SizedBox(height: Gap.lg),
                  _ConsentField(
                    value: _consent,
                    onChanged: (v) => setState(() => _consent = v),
                  ),
                  const SizedBox(height: Gap.lg),
                  if (_error != null) ...[
                    FormErrorBox(_error!),
                    const SizedBox(height: Gap.md),
                  ],
                  LoadingFilledButton(label: 'Kayıt ol', loading: _loading, onPressed: _submit),
                  const SizedBox(height: Gap.md),
                  AuthSwitchLink(
                    question: 'Zaten hesabın var mı?',
                    action: 'Giriş yap',
                    onPressed: _toLogin,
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

/// Zorunlu gizlilik onayı.
class _ConsentField extends StatelessWidget {
  const _ConsentField({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  static const text = 'Telefon numaram paylaşılmaz; iletişim yalnızca uygulama içinden yapılır.';

  @override
  Widget build(BuildContext context) {
    return FormField<bool>(
      initialValue: value,
      validator: (v) => v == true ? null : 'Devam etmek için onaylaman gerekiyor',
      builder: (field) {
        final theme = Theme.of(context);
        final scheme = theme.colorScheme;
        final checked = field.value ?? false;

        void toggle(bool next) {
          field.didChange(next);
          if (field.hasError) field.validate();
          onChanged(next);
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Material(
              color: scheme.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(Gap.radiusSm),
                side: BorderSide(color: field.hasError ? scheme.error : scheme.outlineVariant),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => toggle(!checked),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(Gap.xs, Gap.xs, Gap.md, Gap.xs),
                  child: Row(
                    children: [
                      Checkbox(value: checked, onChanged: (v) => toggle(v ?? false)),
                      const SizedBox(width: Gap.xs),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: Gap.sm),
                          child: Text(text, style: theme.textTheme.bodyMedium),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (field.hasError)
              Padding(
                padding: const EdgeInsets.fromLTRB(Gap.md, 6, Gap.md, 0),
                child: Text(field.errorText!, style: theme.textTheme.bodySmall?.copyWith(color: scheme.error)),
              ),
          ],
        );
      },
    );
  }
}
