import 'package:material_ui/material_ui.dart';

import '../models/product.dart';
import '../theme/app_colors.dart';
import 'animations.dart';

/// Etiqueta do Hero da imagem (igual no cartão e no detalhe).
String productHeroTag(Product product) => 'product-image-${product.id}';

class ProductCard extends StatelessWidget {
  final Product product;
  final bool isFavorite;
  final VoidCallback onFavoriteTap;
  final VoidCallback? onTap;

  const ProductCard({
    super.key,
    required this.product,
    required this.isFavorite,
    required this.onFavoriteTap,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return PressScale(
      pressedScale: 0.97,
      child: GestureDetector(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    // Hero: a imagem "voa" até ao ecrã de detalhe
                    child: Hero(
                      tag: productHeroTag(product),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: _buildImage(),
                      ),
                    ),
                  ),
                  // Botão do coração: círculo bege com ícone ameixa
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Material(
                      color: AppColors.bege,
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: onFavoriteTap,
                        child: Padding(
                          padding: const EdgeInsets.all(6),
                          child: PopOnChange(
                            value: isFavorite,
                            child: Icon(
                              isFavorite
                                  ? Icons.favorite
                                  : Icons.favorite_border,
                              size: 20,
                              color: AppColors.ameixa,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            // Nome e preço: bege sobre o fundo ameixa
            Text(
              product.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppColors.bege,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              product.formattedPrice,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.bege,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImage() {
    final url = product.imageUrl;

    // Sem imagem: mostra o quadrado oliva com o ícone de roupa
    if (url == null || url.isEmpty) {
      return _placeholder();
    }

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
        child: Icon(Icons.checkroom, size: 48, color: AppColors.bege),
      ),
    );
  }
}
