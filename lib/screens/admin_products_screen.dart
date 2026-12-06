import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../models/product.dart';
import '../services/product_service.dart';
import '../state/providers.dart';
import '../theme/app_colors.dart';
import '../widgets/animations.dart';
import '../widgets/app_text_field.dart';

const TextStyle _textoClaro = TextStyle(color: AppColors.bege);

/// Grava [product] e atualiza a loja. Devolve `null` se correu bem,
/// ou a mensagem de erro.
Future<String?> _save(WidgetRef ref, Product product) async {
  try {
    await ref.read(productServiceProvider).saveProduct(product);
    ref.invalidate(adminProductsProvider);
    ref.invalidate(productListProvider); // a loja volta a ler os produtos
    return null;
  } on ProductException catch (e) {
    return e.message;
  }
}

void _showMessage(ScaffoldMessengerState messenger, String text) {
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      backgroundColor: AppColors.oliva,
      content: Text(text, style: _textoClaro),
    ),
  );
}

/// Interruptor "na loja / escondido" nas cores da Wartry.
class _VisibleSwitch extends StatelessWidget {
  final bool value;
  final ValueChanged<bool>? onChanged;

  const _VisibleSwitch({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) => Switch(
    value: value,
    onChanged: onChanged,
    activeThumbColor: AppColors.ameixa,
    activeTrackColor: AppColors.bege,
    inactiveThumbColor: AppColors.bege,
    inactiveTrackColor: AppColors.ameixa,
    trackOutlineColor: const WidgetStatePropertyAll(AppColors.bege),
  );
}

/// Ecrã "Gerir produtos" (só administradores): todas as peças, incluindo
/// as escondidas. Tocar numa abre a edição; "Novo produto" cria uma.
class AdminProductsScreen extends ConsumerStatefulWidget {
  const AdminProductsScreen({super.key});

  @override
  ConsumerState<AdminProductsScreen> createState() =>
      _AdminProductsScreenState();
}

class _AdminProductsScreenState extends ConsumerState<AdminProductsScreen> {
  /// Produto a ser escondido/mostrado agora (desativa o interruptor dele).
  String? _busyId;

  Future<void> _toggleHidden(Product product, bool visible) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busyId = product.id);
    final error = await _save(ref, product.copyWith(hidden: !visible));
    if (!mounted) return;
    setState(() => _busyId = null);
    _showMessage(
      messenger,
      error ??
          (visible
              ? '"${product.name}" está na loja.'
              : '"${product.name}" ficou escondido.'),
    );
  }

  /// A pôr datas nos produtos que não têm (desativa o botão).
  bool _fillingDates = false;

  /// Grava `createdAt` nos produtos sem data, para "Novidades" ordenar bem.
  Future<void> _fillDates(List<Product> undated) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _fillingDates = true);
    String? error;
    try {
      await fillMissingDates(ref.read(productServiceProvider), undated);
    } on ProductException catch (e) {
      error = e.message;
    }
    ref.invalidate(adminProductsProvider);
    ref.invalidate(productListProvider);
    if (!mounted) return;
    setState(() => _fillingDates = false);
    _showMessage(
      messenger,
      error ?? 'Datas gravadas em ${undated.length} produtos.',
    );
  }

  /// Aviso "N produtos sem data" com o botão "Pôr datas".
  Widget _buildUndatedBanner(List<Product> undated) => Material(
    color: AppColors.bege,
    borderRadius: BorderRadius.circular(12),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '${undated.length} produtos sem data: em "Novidades" '
              'ficam no fim.',
              style: const TextStyle(color: AppColors.ameixa),
            ),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: AppColors.oliva),
            onPressed: _fillingDates ? null : () => _fillDates(undated),
            child: const Text('Pôr datas'),
          ),
        ],
      ),
    ),
  );

  void _open([Product? product]) {
    final all = ref.read(adminProductsProvider).value ?? const <Product>[];
    final categories = {for (final p in all) p.category}.toList()..sort();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            ProductEditScreen(product: product, categories: categories),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final products = ref.watch(adminProductsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Gerir produtos')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.bege,
        foregroundColor: AppColors.ameixa,
        icon: const Icon(Icons.add),
        label: const Text('Novo produto'),
        onPressed: () => _open(),
      ),
      body: products.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.bege),
        ),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('$e', textAlign: TextAlign.center, style: _textoClaro),
                const SizedBox(height: 12),
                TextButton(
                  style: TextButton.styleFrom(foregroundColor: AppColors.bege),
                  onPressed: () => ref.invalidate(adminProductsProvider),
                  child: const Text('Tentar outra vez'),
                ),
              ],
            ),
          ),
        ),
        data: (all) {
          final hidden = all.where((p) => p.hidden).length;
          return RefreshIndicator(
            color: AppColors.ameixa,
            backgroundColor: AppColors.bege,
            onRefresh: () => ref.refresh(adminProductsProvider.future),
            child: ListView.separated(
              // Espaço em baixo para o botão "Novo produto" não tapar nada
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              itemCount: all.length + 1,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, i) {
                if (i == 0) {
                  final undated = all.where((p) => p.createdAt == null);
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        '${all.length} produtos · '
                        '${all.length - hidden} na loja'
                        '${hidden > 0 ? ' · $hidden escondidos' : ''}',
                        style: _textoClaro,
                      ),
                      if (undated.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        _buildUndatedBanner(undated.toList()),
                      ],
                    ],
                  );
                }
                final product = all[i - 1];
                return FadeSlideIn(
                  index: i - 1,
                  child: _AdminProductCard(
                    product: product,
                    busy: _busyId == product.id,
                    onTap: () => _open(product),
                    onVisibleChanged: (v) => _toggleHidden(product, v),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

/// Cartão de um produto: nome, categoria, preço, tamanhos e o interruptor
/// "Na loja".
class _AdminProductCard extends StatelessWidget {
  final Product product;
  final bool busy;
  final VoidCallback onTap;
  final ValueChanged<bool> onVisibleChanged;

  const _AdminProductCard({
    required this.product,
    required this.busy,
    required this.onTap,
    required this.onVisibleChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: product.hidden ? AppColors.ameixa : AppColors.oliva,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: product.hidden
            ? const BorderSide(color: AppColors.oliva, width: 2)
            : BorderSide.none,
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      style: const TextStyle(
                        color: AppColors.bege,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${product.category} · ${product.formattedPrice}',
                      style: _textoClaro,
                    ),
                    Text(
                      product.hidden
                          ? 'Escondido · ${product.sizes.join(', ')}'
                          : product.sizes.join(', '),
                      style: _textoClaro,
                    ),
                  ],
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _VisibleSwitch(
                    value: !product.hidden,
                    onChanged: busy ? null : onVisibleChanged,
                  ),
                  Text(
                    product.hidden ? 'Escondido' : 'Na loja',
                    style: const TextStyle(color: AppColors.bege, fontSize: 12),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Formulário para criar ([product] nulo) ou editar um produto.
class ProductEditScreen extends ConsumerStatefulWidget {
  final Product? product;

  /// Categorias que já existem, para escolher com um toque.
  final List<String> categories;

  const ProductEditScreen({
    super.key,
    this.product,
    this.categories = const [],
  });

  @override
  ConsumerState<ProductEditScreen> createState() => _ProductEditScreenState();
}

class _ProductEditScreenState extends ConsumerState<ProductEditScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.product?.name);
  late final _description = TextEditingController(
    text: widget.product?.description,
  );
  late final _price = TextEditingController(
    text: widget.product?.price.toStringAsFixed(2).replaceAll('.', ','),
  );
  late final _category = TextEditingController(text: widget.product?.category);
  late final _sizes = TextEditingController(
    text: widget.product?.sizes.join(', '),
  );
  late bool _visible = !(widget.product?.hidden ?? false);
  bool _saving = false;

  bool get _isNew => widget.product == null;

  @override
  void dispose() {
    for (final c in [_name, _description, _price, _category, _sizes]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    final base =
        widget.product ??
        const Product(id: '', name: '', category: '', price: 0, sizes: []);
    final product = base.copyWith(
      name: _name.text.trim(),
      description: _description.text.trim(),
      price: parseEuros(_price.text),
      category: _category.text.trim(),
      sizes: parseSizes(_sizes.text),
      hidden: !_visible,
    );

    setState(() => _saving = true);
    final error = await _save(ref, product);
    if (!mounted) return;
    setState(() => _saving = false);
    if (error != null) {
      _showMessage(messenger, error);
      return;
    }
    _showMessage(
      messenger,
      _isNew ? '"${product.name}" adicionado.' : 'Alterações gravadas.',
    );
    navigator.pop();
  }

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(top: 16, bottom: 6),
    child: Text(
      text,
      style: const TextStyle(
        color: AppColors.bege,
        fontWeight: FontWeight.w700,
      ),
    ),
  );

  String? _required(String? v) =>
      (v == null || v.trim().isEmpty) ? 'Preenche este campo.' : null;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isNew ? 'Novo produto' : 'Editar produto')),
      body: Form(
        key: _formKey,
        // SingleChildScrollView (e não ListView): todos os campos ficam
        // construídos, para o `validate()` os verificar mesmo fora do ecrã.
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _label('Nome'),
              AppTextField(
                label: 'ex.: T-shirt Oversize Preta',
                icon: Icons.label_outline,
                controller: _name,
                textInputAction: TextInputAction.next,
                validator: (v) {
                  final err = _required(v);
                  if (err != null) return err;
                  return v!.trim().length > 80 ? 'No máximo 80 letras.' : null;
                },
              ),
              _label('Descrição (opcional)'),
              AppTextField(
                label: 'Tecido, corte, como veste...',
                icon: Icons.notes_outlined,
                controller: _description,
                maxLines: 5,
                keyboardType: TextInputType.multiline,
                validator: (v) => (v?.trim().length ?? 0) > 1000
                    ? 'No máximo 1000 letras.'
                    : null,
              ),
              _label('Preço (€)'),
              AppTextField(
                label: 'ex.: 19,90',
                icon: Icons.euro,
                controller: _price,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                textInputAction: TextInputAction.next,
                validator: (v) => parseEuros(v ?? '') == null
                    ? 'Escreve um preço, ex.: 19,90'
                    : null,
              ),
              _label('Categoria'),
              AppTextField(
                label: 'ex.: T-shirts',
                icon: Icons.category_outlined,
                controller: _category,
                textInputAction: TextInputAction.next,
                validator: _required,
              ),
              if (widget.categories.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final c in widget.categories)
                      PressScale(
                        child: ActionChip(
                          label: Text(c),
                          backgroundColor: AppColors.oliva,
                          side: BorderSide.none,
                          labelStyle: _textoClaro,
                          onPressed: () => setState(() => _category.text = c),
                        ),
                      ),
                  ],
                ),
              ],
              _label('Tamanhos (separados por vírgulas)'),
              AppTextField(
                label: 'ex.: S, M, L, XL',
                icon: Icons.straighten,
                controller: _sizes,
                validator: (v) => parseSizes(v ?? '').isEmpty
                    ? 'Põe pelo menos um tamanho (ou "Único").'
                    : null,
              ),
              const SizedBox(height: 16),
              Material(
                color: AppColors.oliva,
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          _visible
                              ? 'Na loja (os clientes veem-no)'
                              : 'Escondido (os clientes não o veem)',
                          style: _textoClaro,
                        ),
                      ),
                      _VisibleSwitch(
                        value: _visible,
                        onChanged: (v) => setState(() => _visible = v),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              PressScale(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.bege,
                    foregroundColor: AppColors.ameixa,
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: _saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.ameixa,
                          ),
                        )
                      : const Icon(Icons.check),
                  label: Text(
                    _isNew ? 'Adicionar produto' : 'Gravar alterações',
                  ),
                  onPressed: _saving ? null : _submit,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
