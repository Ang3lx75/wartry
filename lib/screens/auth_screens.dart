import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../services/auth_service.dart';
import '../services/partner_service.dart';
import '../state/providers.dart';
import '../theme/app_colors.dart';
import '../widgets/animations.dart';
import '../widgets/app_text_field.dart';

/// Ecrã "Criar conta": tipo de conta (comprador ou parceiro), nome, email,
/// palavra-passe e confirmação.
class SignUpScreen extends ConsumerStatefulWidget {
  final AuthService auth;
  const SignUpScreen({super.key, required this.auth});

  @override
  ConsumerState<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends ConsumerState<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  /// Tipo de conta escolhido: comprador (por omissão) ou parceiro.
  bool _partner = false;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _error = null);
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);
    try {
      await widget.auth.signUp(
        name: _name.text,
        email: _email.text,
        password: _password.text,
      );
      var welcome = 'Conta criada. Bem-vindo, ${_name.text.trim()}!';
      final uid = widget.auth.currentUser?.id;
      if (_partner && uid != null) {
        // A conta já existe; se o pedido falhar, fica de comprador.
        try {
          await ref
              .read(partnerServiceProvider)
              .request(uid: uid, name: _name.text, email: _email.text);
          welcome =
              'Conta criada. O pedido de parceiro está à espera '
              'de aprovação.';
        } on PartnerException catch (e) {
          welcome = 'Conta criada, mas: ${e.message}';
        }
        ref.invalidate(partnerStatusProvider);
      }
      if (!mounted) return;
      _showWelcome(context, welcome);
      Navigator.of(context).pop();
    } on AuthException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _AuthLayout(
      title: 'Criar conta',
      subtitle: 'Guarda os teus favoritos e faz encomendas.',
      formKey: _formKey,
      error: _error,
      fields: [
        // Só com as contas de parceiro ligadas (kPartnersEnabled)
        if (ref.watch(partnersEnabledProvider))
          _AccountTypePicker(
            partner: _partner,
            onChanged: (value) => setState(() => _partner = value),
          ),
        AppTextField(
          label: 'Nome',
          icon: Icons.person_outline,
          controller: _name,
          validator: AuthValidators.name,
          textInputAction: TextInputAction.next,
        ),
        AppTextField(
          label: 'Email',
          icon: Icons.mail_outline,
          controller: _email,
          validator: AuthValidators.email,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.email],
        ),
        AppTextField(
          label: 'Palavra-passe',
          icon: Icons.lock_outline,
          controller: _password,
          validator: AuthValidators.password,
          isPassword: true,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.newPassword],
        ),
        AppTextField(
          label: 'Confirmar palavra-passe',
          icon: Icons.lock_outline,
          controller: _confirm,
          isPassword: true,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _submit(),
          validator: (value) => value != _password.text
              ? 'As palavras-passe não são iguais.'
              : null,
        ),
      ],
      buttonLabel: 'Criar conta',
      loading: _loading,
      onSubmit: _submit,
      switchText: 'Já tens conta?',
      switchAction: 'Entrar',
      onSwitch: () => Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) =>
              LoginScreen(auth: widget.auth, initialEmail: _email.text.trim()),
        ),
      ),
    );
  }
}

/// Ecrã "Entrar": email e palavra-passe.
class LoginScreen extends StatefulWidget {
  final AuthService auth;

  /// Email já escrito ao abrir (o da última conta que entrou neste aparelho).
  final String initialEmail;

  const LoginScreen({super.key, required this.auth, this.initialEmail = ''});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.initialEmail);
  final _password = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _error = null);
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);
    try {
      await widget.auth.signIn(email: _email.text, password: _password.text);
      if (!mounted) return;
      final name = widget.auth.currentUser?.name ?? '';
      _showWelcome(context, 'Olá de novo, $name!');
      Navigator.of(context).pop();
    } on AuthException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _AuthLayout(
      title: 'Entrar',
      subtitle: 'Bem-vindo de volta à Wartry.',
      formKey: _formKey,
      error: _error,
      fields: [
        AppTextField(
          label: 'Email',
          icon: Icons.mail_outline,
          controller: _email,
          validator: AuthValidators.email,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.email],
        ),
        AppTextField(
          label: 'Palavra-passe',
          icon: Icons.lock_outline,
          controller: _password,
          autofillHints: const [AutofillHints.password],
          validator: (v) =>
              (v == null || v.isEmpty) ? 'Escreve a tua palavra-passe.' : null,
          isPassword: true,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _submit(),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            style: TextButton.styleFrom(foregroundColor: AppColors.bege),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => ForgotPasswordScreen(
                  auth: widget.auth,
                  initialEmail: _email.text,
                ),
              ),
            ),
            child: const Text('Esqueci-me da palavra-passe'),
          ),
        ),
      ],
      buttonLabel: 'Entrar',
      loading: _loading,
      onSubmit: _submit,
      switchText: 'Ainda não tens conta?',
      switchAction: 'Criar conta',
      onSwitch: () => Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => SignUpScreen(auth: widget.auth)),
      ),
    );
  }
}

/// Pede o email e manda um link para escolher uma palavra-passe nova.
class ForgotPasswordScreen extends StatefulWidget {
  final AuthService auth;
  final String initialEmail;
  const ForgotPasswordScreen({
    super.key,
    required this.auth,
    this.initialEmail = '',
  });

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.initialEmail.trim());
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _error = null);
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);
    try {
      await widget.auth.sendPasswordReset(email: _email.text);
      if (!mounted) return;
      _showWelcome(
        context,
        'Se houver uma conta com ${_email.text.trim()}, enviámos um link '
        'para mudares a palavra-passe. Vê também o spam.',
      );
      Navigator.of(context).pop();
    } on AuthException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _AuthLayout(
      title: 'Recuperar acesso',
      subtitle:
          'Enviamos-te um email com um link para alterares '
          'a palavra-passe.',
      formKey: _formKey,
      error: _error,
      fields: [
        AppTextField(
          label: 'Email',
          icon: Icons.mail_outline,
          controller: _email,
          validator: AuthValidators.email,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _submit(),
          autofillHints: const [AutofillHints.email],
        ),
      ],
      buttonLabel: 'Enviar link',
      loading: _loading,
      onSubmit: _submit,
      switchText: 'Lembraste-te?',
      switchAction: 'Entrar',
      onSwitch: () => Navigator.of(context).pop(),
    );
  }
}

void _showWelcome(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        backgroundColor: AppColors.oliva,
        content: Text(message, style: const TextStyle(color: AppColors.bege)),
      ),
    );
}

/// Escolha do tipo de conta ao criar conta: "Comprador" ou "Parceiro".
class _AccountTypePicker extends StatelessWidget {
  final bool partner;
  final ValueChanged<bool> onChanged;

  const _AccountTypePicker({required this.partner, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment(
              value: false,
              label: Text('Comprador'),
              icon: Icon(Icons.shopping_bag_outlined),
            ),
            ButtonSegment(
              value: true,
              label: Text('Parceiro'),
              icon: Icon(Icons.storefront_outlined),
            ),
          ],
          selected: {partner},
          showSelectedIcon: false,
          onSelectionChanged: (value) => onChanged(value.first),
          style: SegmentedButton.styleFrom(
            backgroundColor: AppColors.ameixa,
            foregroundColor: AppColors.bege,
            selectedBackgroundColor: AppColors.bege,
            selectedForegroundColor: AppColors.ameixa,
            side: const BorderSide(color: AppColors.bege, width: 1.5),
            minimumSize: const Size.fromHeight(48),
            textStyle: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          partner
              ? 'Vendes as tuas peças na Wartry. O pedido fica à espera de '
                    'aprovação; entretanto podes comprar normalmente.'
              : 'Compras peças, guardas favoritos e fazes encomendas.',
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.bege, fontSize: 13),
        ),
      ],
    );
  }
}

/// Aspeto comum aos dois ecrãs: título, campos, erro, botão e link de troca.
class _AuthLayout extends StatelessWidget {
  final String title;
  final String subtitle;
  final GlobalKey<FormState> formKey;
  final List<Widget> fields;
  final String? error;
  final String buttonLabel;
  final bool loading;
  final VoidCallback onSubmit;
  final String switchText;
  final String switchAction;
  final VoidCallback onSwitch;

  const _AuthLayout({
    required this.title,
    required this.subtitle,
    required this.formKey,
    required this.fields,
    required this.error,
    required this.buttonLabel,
    required this.loading,
    required this.onSubmit,
    required this.switchText,
    required this.switchAction,
    required this.onSwitch,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        // AutofillGroup: o telemóvel/navegador sugere o email e a
        // palavra-passe guardados e oferece-se para os guardar ao entrar.
        child: AutofillGroup(
          child: Form(
            key: formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: AppColors.bege,
                  ),
                ),
                const SizedBox(height: 6),
                Text(subtitle, style: const TextStyle(color: AppColors.bege)),
                const SizedBox(height: 28),
                for (final field in fields) ...[
                  field,
                  const SizedBox(height: 14),
                ],

                // Erro vindo do serviço (ex.: email já usado)
                if (error != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.oliva,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.error_outline, color: AppColors.bege),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            error!,
                            style: const TextStyle(color: AppColors.bege),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                ],

                const SizedBox(height: 8),
                PressScale(
                  child: SizedBox(
                    height: 52,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.bege,
                        foregroundColor: AppColors.ameixa,
                        disabledBackgroundColor: AppColors.bege,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      onPressed: loading ? null : onSubmit,
                      child: loading
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: AppColors.ameixa,
                              ),
                            )
                          : Text(buttonLabel),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                // Wrap em vez de Row: se não couber numa linha, passa para a seguinte
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      switchText,
                      style: const TextStyle(color: AppColors.bege),
                    ),
                    TextButton(
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.bege,
                      ),
                      onPressed: onSwitch,
                      child: Text(
                        switchAction,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          decoration: TextDecoration.underline,
                          decorationColor: AppColors.bege,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
