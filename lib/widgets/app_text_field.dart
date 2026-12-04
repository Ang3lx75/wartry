import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Campo de texto com o estilo da Wartry: fundo bege, texto ameixa.
/// Se [isPassword] for verdadeiro, esconde o texto e mostra o botão do olho.
class AppTextField extends StatefulWidget {
  final String label;
  final IconData icon;
  final TextEditingController controller;
  final String? Function(String?)? validator;
  final bool isPassword;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final void Function(String)? onSubmitted;

  /// Dicas para o preenchimento automático do telemóvel / navegador
  /// (ex.: `AutofillHints.email`, `AutofillHints.password`).
  final Iterable<String>? autofillHints;

  /// Mais de 1 para textos compridos (ex.: descrição de um produto).
  final int maxLines;

  const AppTextField({
    super.key,
    required this.label,
    required this.icon,
    required this.controller,
    this.validator,
    this.isPassword = false,
    this.keyboardType,
    this.textInputAction,
    this.onSubmitted,
    this.autofillHints,
    this.maxLines = 1,
  });

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  late bool _hidden = widget.isPassword;

  @override
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide.none,
    );

    return TextFormField(
      controller: widget.controller,
      validator: widget.validator,
      obscureText: _hidden,
      keyboardType: widget.keyboardType,
      textInputAction: widget.textInputAction,
      onFieldSubmitted: widget.onSubmitted,
      autofillHints: widget.autofillHints,
      minLines: widget.maxLines > 1 ? 2 : null,
      maxLines: widget.isPassword ? 1 : widget.maxLines,
      autocorrect: !widget.isPassword,
      enableSuggestions: !widget.isPassword,
      style: const TextStyle(color: AppColors.ameixa),
      cursorColor: AppColors.ameixa,
      decoration: InputDecoration(
        hintText: widget.label,
        hintStyle: const TextStyle(color: AppColors.oliva),
        prefixIcon: Icon(widget.icon, color: AppColors.ameixa),
        suffixIcon: widget.isPassword
            ? IconButton(
                tooltip: _hidden
                    ? 'Mostrar palavra-passe'
                    : 'Esconder palavra-passe',
                icon: Icon(
                  _hidden
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: AppColors.ameixa,
                ),
                onPressed: () => setState(() => _hidden = !_hidden),
              )
            : null,
        filled: true,
        fillColor: AppColors.bege,
        border: border,
        enabledBorder: border,
        focusedBorder: border,
        errorBorder: border,
        focusedErrorBorder: border,
        // Mensagem de erro em bege, para se ler bem sobre o fundo ameixa
        errorStyle: const TextStyle(
          color: AppColors.bege,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
