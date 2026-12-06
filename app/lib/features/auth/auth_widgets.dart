import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoActivityIndicator;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/app_config.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_icons.dart';
import '../../core/widgets/app_logo.dart';

/// Durum çubuğu yazılarını zemine göre (açıkta koyu, koyuda açık) ayarlar.
/// Gezinme çubuğu olmayan giriş ekranları için.
class StatusBarStyle extends StatelessWidget {
  const StatusBarStyle({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final dark = AppPalette.of(context).isDark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: child,
    );
  }
}

/// Giriş akışının üst kısmı: uygulama simgesi, ad ve tek satırlık açıklama.
class AuthHeader extends StatelessWidget {
  const AuthHeader({super.key, this.subtitle = AppConfig.appTagline, this.logoSize = 80});

  final String subtitle;
  final double logoSize;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Column(
      children: [
        AppLogo(size: logoSize),
        const SizedBox(height: Gap.lg),
        Semantics(header: true, child: const AppWordmark()),
        const SizedBox(height: Gap.xs),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: AppText.subheadline.copyWith(color: p.secondaryLabel),
        ),
      ],
    );
  }
}

/// iOS tarzı gruplu alanlar: yuvarlak köşeli hücre, alanlar arasında ince
/// ayırıcı. Altında hata satırları (varsa) ya da açıklama gösterilir.
class AuthFieldGroup extends StatelessWidget {
  const AuthFieldGroup({super.key, required this.children, this.errors = const [], this.footer});

  final List<Widget> children;
  final List<String> errors;
  final String? footer;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(color: p.cell, borderRadius: BorderRadius.circular(Gap.radius)),
          child: Column(
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0)
                  Padding(
                    padding: const EdgeInsets.only(left: Gap.lg),
                    child: Container(height: 0.5, color: p.separator),
                  ),
                children[i],
              ],
            ],
          ),
        ),
        if (errors.isNotEmpty)
          FormErrorText.lines(errors)
        else if (footer != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(Gap.lg, 6, Gap.lg, 0),
            child: Text(footer!, style: AppText.footnote.copyWith(color: p.secondaryLabel)),
          ),
      ],
    );
  }
}

/// Gruplu hücre içindeki metin alanı: yer tutucu metinli, kenarlıksız.
class AuthTextField extends StatelessWidget {
  const AuthTextField({
    super.key,
    required this.controller,
    required this.placeholder,
    this.focusNode,
    this.keyboardType,
    this.textInputAction = TextInputAction.next,
    this.textCapitalization = TextCapitalization.none,
    this.autofillHints,
    this.onChanged,
    this.onSubmitted,
    this.obscureText = false,
    this.suffix,
    this.autofocus = false,
  });

  final TextEditingController controller;
  final String placeholder;
  final FocusNode? focusNode;
  final TextInputType? keyboardType;
  final TextInputAction textInputAction;
  final TextCapitalization textCapitalization;
  final Iterable<String>? autofillHints;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool obscureText;
  final Widget? suffix;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final email = keyboardType == TextInputType.emailAddress;
    const none = InputBorder.none;
    return TextField(
      controller: controller,
      focusNode: focusNode,
      autofocus: autofocus,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      textCapitalization: textCapitalization,
      autofillHints: autofillHints,
      autocorrect: !(email || obscureText),
      enableSuggestions: !(email || obscureText),
      obscureText: obscureText,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      style: AppText.body.copyWith(color: p.label),
      decoration: InputDecoration(
        hintText: placeholder,
        filled: false,
        border: none,
        enabledBorder: none,
        focusedBorder: none,
        errorBorder: none,
        focusedErrorBorder: none,
        disabledBorder: none,
        contentPadding: const EdgeInsets.symmetric(horizontal: Gap.lg, vertical: 14),
        suffixIcon: suffix,
        suffixIconConstraints: const BoxConstraints(minWidth: Gap.minTap, minHeight: Gap.minTap),
      ),
    );
  }
}

/// Göster/gizle düğmeli şifre alanı.
class PasswordField extends StatefulWidget {
  const PasswordField({
    super.key,
    required this.controller,
    required this.placeholder,
    this.focusNode,
    this.textInputAction = TextInputAction.done,
    this.onChanged,
    this.onSubmitted,
    this.autofillHints = const [AutofillHints.password],
  });

  final TextEditingController controller;
  final String placeholder;
  final FocusNode? focusNode;
  final TextInputAction textInputAction;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final Iterable<String> autofillHints;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _obscure = true;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return AuthTextField(
      controller: widget.controller,
      focusNode: widget.focusNode,
      placeholder: widget.placeholder,
      obscureText: _obscure,
      keyboardType: TextInputType.visiblePassword,
      textInputAction: widget.textInputAction,
      autofillHints: widget.autofillHints,
      onChanged: widget.onChanged,
      onSubmitted: widget.onSubmitted,
      suffix: Padding(
        padding: const EdgeInsets.only(right: Gap.xs),
        child: IconButton(
          tooltip: _obscure ? 'Şifreyi göster' : 'Şifreyi gizle',
          onPressed: () => setState(() => _obscure = !_obscure),
          icon: Icon(_obscure ? AppIcons.eye : AppIcons.eyeSlash, size: 20, color: p.secondaryLabel),
        ),
      ),
    );
  }
}

/// Form altındaki hata metni: kırmızı, dipnot boyutunda, ekran okuyucuya duyurulur.
class FormErrorText extends StatelessWidget {
  FormErrorText(String message, {super.key}) : messages = [message];
  const FormErrorText.lines(this.messages, {super.key});

  final List<String> messages;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final style = AppText.footnote.copyWith(color: p.danger);
    return Semantics(
      liveRegion: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(Gap.lg, 6, Gap.lg, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final m in messages) Text(m, style: style),
          ],
        ),
      ),
    );
  }
}

/// İşlem sürerken yerinde dönen gösterge gösteren tam genişlikte ana düğme.
class LoadingFilledButton extends StatelessWidget {
  const LoadingFilledButton({
    super.key,
    required this.label,
    required this.loading,
    required this.onPressed,
  });

  final String label;
  final bool loading;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return SizedBox(
      width: double.infinity,
      child: FilledButton(
        onPressed: loading ? () {} : onPressed,
        child: loading
            ? Semantics(label: '$label sürüyor', child: CupertinoActivityIndicator(color: p.onTint))
            : Text(label),
      ),
    );
  }
}

/// "Hesabınız yok mu? Kayıt olun" gibi alt bağlantı satırı.
class AuthSwitchLink extends StatelessWidget {
  const AuthSwitchLink({super.key, required this.question, required this.action, required this.onPressed});

  final String question;
  final String action;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(question, style: AppText.subheadline.copyWith(color: p.secondaryLabel)),
        TextButton(
          onPressed: onPressed,
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            textStyle: AppText.subheadline.copyWith(fontWeight: FontWeight.w600),
          ),
          child: Text(action),
        ),
      ],
    );
  }
}

/// Giriş ekranlarının ortak kaydırılabilir gövdesi: içerik ortada, en fazla
/// 440 pt genişlikte; [bottom] ekranın altına yaslanır.
class AuthScrollBody extends StatelessWidget {
  const AuthScrollBody({super.key, required this.child, this.bottom, this.top = Gap.xl});

  final Widget child;
  final Widget? bottom;
  final double top;

  @override
  Widget build(BuildContext context) {
    Widget constrain(Widget w) => Center(
          child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 440), child: w),
        );
    return CustomScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverSafeArea(
          bottom: false,
          sliver: SliverPadding(
            padding: EdgeInsets.fromLTRB(Gap.page, top, Gap.page, 0),
            sliver: SliverToBoxAdapter(child: constrain(child)),
          ),
        ),
        SliverFillRemaining(
          hasScrollBody: false,
          child: SafeArea(
            top: false,
            minimum: const EdgeInsets.only(bottom: Gap.sm),
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(Gap.page, Gap.xl, Gap.page, 0),
                child: bottom == null ? const SizedBox.shrink() : constrain(bottom!),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
