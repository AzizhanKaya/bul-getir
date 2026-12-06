import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_icons.dart';
import '../../core/widgets/ios_page.dart';
import '../../data/repositories/auth_controller.dart';
import 'auth_widgets.dart';

/// Okul e-postasıyla hesap açma.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  static const consentText =
      'Telefon numaramın paylaşılmayacağını ve iletişimin yalnızca uygulama içinden yapılacağını kabul ediyorum.';

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _password2 = TextEditingController();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();
  final _password2Focus = FocusNode();

  bool _consent = false;
  bool _loading = false;

  /// İlk gönderim denemesinden sonra alan hataları canlı gösterilir.
  bool _validated = false;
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

  List<String> get _identityErrors => [
        AuthController.validateName(_name.text),
        AuthController.validateSchoolEmail(_email.text),
      ].nonNulls.toList();

  List<String> get _passwordErrors {
    final first = AuthController.validatePassword(_password.text);
    if (first != null) return [first];
    if (_password2.text.isEmpty) return const ['Şifreyi tekrar girin'];
    if (_password2.text != _password.text) return const ['Şifreler eşleşmiyor'];
    return const [];
  }

  String? get _consentError => _consent ? null : 'Devam etmek için onaylamanız gerekiyor';

  bool get _valid => _identityErrors.isEmpty && _passwordErrors.isEmpty && _consentError == null;

  void _changed(String _) {
    if (_validated || _error != null) setState(() => _error = null);
  }

  Future<void> _submit() async {
    if (_loading) return;
    setState(() {
      _error = null;
      _validated = true;
    });
    if (!_valid) return;
    FocusScope.of(context).unfocus();
    final auth = context.read<AuthController>();
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _loading = true);
    try {
      await auth.register(name: _name.text, email: _email.text, password: _password.text);
      TextInput.finishAutofillContext();
      messenger.showSnackBar(const SnackBar(
        content: Text('Hoş geldiniz. Doğrulama bağlantısını e-postanıza gönderdik.'),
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
    return InlinePage(
      title: 'Kayıt ol',
      body: AuthScrollBody(
        bottom: AuthSwitchLink(
          question: 'Zaten hesabınız var mı?',
          action: 'Giriş yapın',
          onPressed: _toLogin,
        ),
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const AuthHeader(
                logoSize: 64,
                subtitle: 'İlan açmak ve mesajlaşmak için okul e-postanızla hesap oluşturun.',
              ),
              const SizedBox(height: Gap.xxl),
              AuthFieldGroup(
                errors: _validated ? _identityErrors : const [],
                children: [
                  AuthTextField(
                    controller: _name,
                    placeholder: 'Ad soyad',
                    keyboardType: TextInputType.name,
                    textCapitalization: TextCapitalization.words,
                    autofillHints: const [AutofillHints.name],
                    onChanged: _changed,
                    onSubmitted: (_) => _emailFocus.requestFocus(),
                  ),
                  AuthTextField(
                    controller: _email,
                    focusNode: _emailFocus,
                    placeholder: 'Okul e-postası',
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.email, AutofillHints.newUsername],
                    onChanged: _changed,
                    onSubmitted: (_) => _passwordFocus.requestFocus(),
                  ),
                ],
              ),
              const SizedBox(height: Gap.xl),
              AuthFieldGroup(
                errors: _validated ? _passwordErrors : const [],
                footer: 'En az 6 karakter.',
                children: [
                  PasswordField(
                    controller: _password,
                    focusNode: _passwordFocus,
                    placeholder: 'Şifre',
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.newPassword],
                    onChanged: _changed,
                    onSubmitted: (_) => _password2Focus.requestFocus(),
                  ),
                  PasswordField(
                    controller: _password2,
                    focusNode: _password2Focus,
                    placeholder: 'Şifre tekrar',
                    autofillHints: const [AutofillHints.newPassword],
                    onChanged: _changed,
                    onSubmitted: (_) => _submit(),
                  ),
                ],
              ),
              const SizedBox(height: Gap.xl),
              AuthFieldGroup(
                errors: _validated && _consentError != null ? [_consentError!] : const [],
                children: [
                  _ConsentRow(
                    value: _consent,
                    onChanged: (v) => setState(() {
                      _consent = v;
                      _error = null;
                    }),
                  ),
                ],
              ),
              if (_error != null) FormErrorText(_error!),
              const SizedBox(height: Gap.xl),
              LoadingFilledButton(label: 'Kayıt ol', loading: _loading, onPressed: _submit),
            ],
          ),
        ),
      ),
    );
  }
}

/// Zorunlu gizlilik onayı: iOS onay dairesiyle satır.
class _ConsentRow extends StatelessWidget {
  const _ConsentRow({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Semantics(
      checked: value,
      button: true,
      label: RegisterScreen.consentText,
      excludeSemantics: true,
      child: InkWell(
        onTap: () => onChanged(!value),
        borderRadius: BorderRadius.circular(Gap.radius),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Gap.md, Gap.md, Gap.lg, Gap.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AnimatedSwitcher(
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 180),
                child: Icon(
                  value ? AppIcons.checkCircle : AppIcons.unchecked,
                  key: ValueKey(value),
                  size: 24,
                  color: value ? p.tint : p.tertiaryLabel,
                ),
              ),
              const SizedBox(width: Gap.md),
              Expanded(
                child: Text(
                  RegisterScreen.consentText,
                  style: AppText.subheadline.copyWith(color: p.label),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
