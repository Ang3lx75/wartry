import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../models/product.dart';
import '../state/providers.dart';
import '../theme/app_colors.dart';
import '../widgets/animations.dart';
import '../widgets/product_card.dart' show productHeroTag;

/// Ecrã com os detalhes de um produto: imagem grande, preço,
/// escolha do tamanho e botão para adicionar ao carrinho.
/// Favoritos e carrinho vêm dos providers (partilhados com o Início).
class ProductDetailScreen extends ConsumerStatefulWidget {
  final Product product;

  const ProductDetailScreen({super.key, required this.product});

  @override
  ConsumerState<ProductDetailScreen> createState() =>
      _ProductDetailScreenState();
}

class _ProductDetailScreenState extends ConsumerState<ProductDetailScreen> {
  String? _selectedSize;

  /// Quantas vezes se adicionou ao carrinho (faz o ícone do botão saltar).
  int _addedCount = 0;

  @override
  void initState() {
    super.initState();
    // Se só há um tamanho (ex.: "Único"), já fica escolhido.
    if (widget.product.sizes.length == 1) {
      _selectedSize = widget.product.sizes.first;
    }
  }

  void _toggleFavorite() =>
      ref.read(favoritesProvider.notifier).toggle(widget.product.id);

  void _addToCart() {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();

    if (_selectedSize == null) {
      messenger.showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.oliva,
          content: Text(
            'Escolhe um tamanho primeiro.',
            style: TextStyle(color: AppColors.bege),
          ),
        ),
      );
      return;
    }

    ref.read(cartProvider).add(widget.product, _selectedSize!);
    setState(() => _addedCount++);

    // Guardamos o Navigator e o separador já: a mensagem pode ser tocada
    // depois de saíres deste ecrã, e aí este ecrã já não existe.
    final navigator = Navigator.of(context);
    final tabs = ref.read(homeTabProvider.notifier);
    void openCart() => tabs.select(HomeTab.carrinho);

    messenger.showSnackBar(
      SnackBar(
        backgroundColor: AppColors.oliva,
        content: Text(
          '${widget.product.name} ($_selectedSize) adicionado ao carrinho.',
          style: const TextStyle(color: AppColors.bege),
        ),
        // Com botão, a mensagem ficaria para sempre; assim some ao fim de 4 s
        persist: false,
        duration: const Duration(seconds: 4),
        action: SnackBarAction(
          label: 'Ver carrinho',
          textColor: AppColors.bege,
          onPressed: () {
            if (mounted) navigator.pop(); // ainda no detalhe? volta atrás
            openCart(); // e abre o separador Carrinho
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    final isFavorite = ref.watch(favoritesProvider).contains(product.id);

    return Scaffold(
      appBar: AppBar(
        title: Text(product.category),
        actions: [
          IconButton(
            tooltip: isFavorite
                ? 'Remover dos favoritos'
                : 'Adicionar aos favoritos',
            icon: PopOnChange(
              value: isFavorite,
              child: Icon(isFavorite ? Icons.favorite : Icons.favorite_border),
            ),
            onPressed: _toggleFavorite,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          // Imagem grande
          AspectRatio(
            aspectRatio: 1,
            child: Hero(
              tag: productHeroTag(product),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: _buildImage(product.imageUrl),
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Nome e preço (entram a subir, um depois do outro)
          FadeSlideIn(
            index: 1,
            offset: 0.3,
            child: Text(
              product.name,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: AppColors.bege,
              ),
            ),
          ),
          const SizedBox(height: 6),
          FadeSlideIn(
            index: 2,
            offset: 0.3,
            child: Text(
              product.formattedPrice,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: AppColors.bege,
              ),
            ),
          ),
          // Descrição (só se o administrador a escreveu)
          if (product.description.isNotEmpty) ...[
            const SizedBox(height: 12),
            FadeSlideIn(
              index: 3,
              offset: 0.3,
              child: Text(
                product.description,
                style: const TextStyle(
                  fontSize: 15,
                  height: 1.4,
                  color: AppColors.bege,
                ),
              ),
            ),
          ],
          const SizedBox(height: 24),

          // Tamanhos
          const Text(
            'Tamanho',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.bege,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: product.sizes.map((size) {
              final selected = _selectedSize == size;
              return PressScale(
                child: ChoiceChip(
                  label: Text(size),
                  selected: selected,
                  backgroundColor: AppColors.bege,
                  selectedColor: AppColors.oliva,
                  showCheckmark: false,
                  side: BorderSide.none,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  labelStyle: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: selected ? AppColors.bege : AppColors.ameixa,
                  ),
                  onSelected: (_) => setState(() => _selectedSize = size),
                ),
              );
            }).toList(),
          ),
        ],
      ),

      // Botão fixo em baixo
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: PressScale(
            child: SizedBox(
              height: 52,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.bege,
                  foregroundColor: AppColors.ameixa,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                icon: PopOnChange(
                  value: _addedCount,
                  maxScale: 1.5,
                  child: const Icon(Icons.shopping_bag_outlined),
                ),
                label: const Text('Adicionar ao carrinho'),
                onPressed: _addToCart,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildImage(String? url) {
    if (url == null || url.isEmpty) return _placeholder();
    return Image.network(
      url,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) => _placeholder(),
    );
  }

  Widget _placeholder() {
    return Container(
      color: AppColors.oliva,
      child: const Center(
        child: Icon(Icons.checkroom, size: 96, color: AppColors.bege),
      ),
    );
  }
}
