import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../models/product.dart';
import '../models/size_profile.dart';
import '../services/size_recommender.dart';
import '../state/providers.dart';
import '../theme/app_colors.dart';
import 'app_text_field.dart';

/// Abre "Qual é o meu tamanho?" para [product]. Devolve o tamanho
/// recomendado depois de gravar as medidas (ou `null` se fechar).
Future<String?> showSizeFinder(BuildContext context, Product product) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.ameixa,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => SizeFinderSheet(product: product),
  );
}

/// Lê um número escrito à mão ("175", "25,5"). `null` se vazio ou inválido.
double? parseMeasure(String text) {
  final v = double.tryParse(text.trim().replaceAll(',', '.'));
  return (v == null || v <= 0 || v.isInfinite) ? null : v;
}

/// Formulário das medidas: altura e peso; "Tenho as medidas" mostra peito
/// e cintura; nos sapatos pede o comprimento do pé.
class SizeFinderSheet extends ConsumerStatefulWidget {
  final Product product;

  const SizeFinderSheet({super.key, required this.product});

  @override
  ConsumerState<SizeFinderSheet> createState() => _SizeFinderSheetState();
}

class _SizeFinderSheetState extends ConsumerState<SizeFinderSheet> {
  final _formKey = GlobalKey<FormState>();
  late final SizeProfile _saved =
      ref.read(sizeProfileProvider).value ?? const SizeProfile();
  late final _height = _controller(_saved.height);
  late final _weight = _controller(_saved.weight);
  late final _chest = _controller(_saved.chest);
  late final _waist = _controller(_saved.waist);
  late final _foot = _controller(_saved.foot);

  /// Mostra peito e cintura (abre logo se já estavam preenchidos).
  late bool _showBody = _saved.chest != null || _saved.waist != null;

  String? _error;

  late final SizeKind _kind = sizeKindOf(widget.product);

  static TextEditingController _controller(double? v) => TextEditingController(
    text: v == null
        ? ''
        : (v == v.roundToDouble()
              ? '${v.round()}'
              : v.toString().replaceAll('.', ',')),
  );

  @override
  void dispose() {
    for (final c in [_height, _weight, _chest, _waist, _foot]) {
      c.dispose();
    }
    super.dispose();
  }

  /// Valida um campo opcional entre [min] e [max].
  String? Function(String?) _range(double min, double max) => (v) {
    if (v == null || v.trim().isEmpty) return null;
    final n = parseMeasure(v);
    if (n == null || n < min || n > max) {
      return 'Entre ${min.round()} e ${max.round()}.';
    }
    return null;
  };

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    // Campos que não estão no ecrã ficam como estavam guardados.
    final shoes = _kind == SizeKind.shoes;
    final body = _showBody && !shoes;
    final profile = SizeProfile(
      height: shoes ? _saved.height : parseMeasure(_height.text),
      weight: shoes ? _saved.weight : parseMeasure(_weight.text),
      chest: body ? parseMeasure(_chest.text) : _saved.chest,
      waist: body ? parseMeasure(_waist.text) : _saved.waist,
      foot: shoes ? parseMeasure(_foot.text) : _saved.foot,
    );
    final missing = missingMeasureFor(widget.product, profile);
    if (missing != null) {
      setState(() => _error = 'Para esta peça falta $missing.');
      return;
    }
    final navigator = Navigator.of(context);
    await ref.read(sizeProfileProvider.notifier).save(profile);
    navigator.pop(recommendSize(widget.product, profile)?.size);
  }

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(top: 12, bottom: 6),
    child: Text(
      text,
      style: const TextStyle(
        color: AppColors.bege,
        fontWeight: FontWeight.w700,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final signedIn = ref.watch(currentUserIdProvider) != null;
    const number = TextInputType.numberWithOptions(decimal: true);

    return Padding(
      // Sobe com o teclado
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Qual é o meu tamanho?',
                style: TextStyle(
                  color: AppColors.bege,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                signedIn
                    ? 'As medidas ficam guardadas na tua conta.'
                    : 'Entra na conta para guardar as medidas.',
                style: const TextStyle(color: AppColors.bege),
              ),
              if (_kind == SizeKind.shoes) ...[
                _label('Comprimento do pé (cm)'),
                AppTextField(
                  label: 'Do calcanhar ao dedo maior, ex.: 26',
                  icon: Icons.straighten,
                  controller: _foot,
                  keyboardType: number,
                  validator: _range(15, 35),
                ),
              ] else ...[
                _label('Altura (cm)'),
                AppTextField(
                  label: 'ex.: 175',
                  icon: Icons.height,
                  controller: _height,
                  keyboardType: number,
                  textInputAction: TextInputAction.next,
                  validator: _range(120, 230),
                ),
                _label('Peso (kg)'),
                AppTextField(
                  label: 'ex.: 70',
                  icon: Icons.monitor_weight_outlined,
                  controller: _weight,
                  keyboardType: number,
                  validator: _range(30, 250),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.bege,
                    ),
                    icon: Icon(
                      _showBody ? Icons.expand_less : Icons.expand_more,
                    ),
                    label: const Text('Tenho as medidas (mais certo)'),
                    onPressed: () => setState(() => _showBody = !_showBody),
                  ),
                ),
                if (_showBody) ...[
                  _label('Peito (cm)'),
                  AppTextField(
                    label: 'À volta, na parte mais larga, ex.: 96',
                    icon: Icons.straighten,
                    controller: _chest,
                    keyboardType: number,
                    textInputAction: TextInputAction.next,
                    validator: _range(60, 160),
                  ),
                  _label('Cintura (cm)'),
                  AppTextField(
                    label: 'À volta, onde apertas as calças, ex.: 82',
                    icon: Icons.straighten,
                    controller: _waist,
                    keyboardType: number,
                    validator: _range(50, 160),
                  ),
                ],
              ],
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: const TextStyle(
                    color: AppColors.bege,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 20),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.bege,
                  foregroundColor: AppColors.ameixa,
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: _submit,
                child: const Text('Ver o meu tamanho'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
