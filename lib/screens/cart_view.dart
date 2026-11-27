import 'package:material_ui/material_ui.dart';
import '../models/product.dart';
import '../services/auth_service.dart';
import '../services/cart_service.dart';
import '../theme/app_colors.dart';

/// Conteúdo do separador Carrinho (vive dentro do ecrã principal).
class CartView extends StatelessWidget {
  final CartService cart;
  final AuthService auth;

  /// Leva ao separador Início (usado quando o carrinho está vazio).
  final VoidCallback onBrowse;

  /// Abre o ecrã Entrar (para quem quer finalizar sem conta).
  final VoidCallback onLogin;

  const CartView({
    super.key,
    required this.cart,
    required this.auth,
    required this.onBrowse,
    required this.onLogin,
  });

  static const TextStyle _textoClaro = TextStyle(color: AppColors.bege);

  void _checkout(BuildContext context) {
    if (!auth.isLoggedIn) {
      onLogin();
      return;
    }
    // Os pagamentos ainda não existem: dizemos isso com honestidade.
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.oliva,
          content: Text(
            'Os pagamentos chegam em breve. O teu carrinho fica guardado.',
            style: TextStyle(color: AppColors.bege),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    // Reconstrói sempre que o carrinho ou a sessão mudam
    return ListenableBuilder(
      listenable: Listenable.merge([cart, auth]),
      builder: (context, _) =>
          cart.isEmpty ? _buildEmpty() : _buildList(context),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.shopping_bag_outlined,
                size: 64, color: AppColors.bege),
            const SizedBox(height: 16),
            const Text(
              'O teu carrinho está vazio.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.bege,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Escolhe um produto e um tamanho para o adicionares aqui.',
              textAlign: TextAlign.center,
              style: _textoClaro,
            ),
            const SizedBox(height: 24),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.bege,
                foregroundColor: AppColors.ameixa,
              ),
              onPressed: onBrowse,
              child: const Text('Ver produtos'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildList(BuildContext context) {
    final items = cart.items;
    final count = cart.totalItems;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Text(
            count == 1 ? '1 peça' : '$count peças',
            style: const TextStyle(
              color: AppColors.bege,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            itemCount: items.length,
            separatorBuilder: (context, index) => const SizedBox(height: 12),
            itemBuilder: (context, index) => _CartLine(
              item: items[index],
              cart: cart,
            ),
          ),
        ),
        _buildSummary(context),
      ],
    );
  }

  /// Caixa de baixo: total e botão de finalizar.
  Widget _buildSummary(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      decoration: const BoxDecoration(
        color: AppColors.oliva,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Text(
                'Total',
                style: TextStyle(color: AppColors.bege, fontSize: 16),
              ),
              const Spacer(),
              Text(
                cart.formattedTotal,
                style: const TextStyle(
                  color: AppColors.bege,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.bege,
              foregroundColor: AppColors.ameixa,
              minimumSize: const Size.fromHeight(52),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              textStyle: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            onPressed: () => _checkout(context),
            child: Text(
              auth.isLoggedIn ? 'Finalizar compra' : 'Entrar para finalizar',
            ),
          ),
        ],
      ),
    );
  }
}

/// Uma linha do carrinho: imagem, nome, tamanho, preço e botões − / +.
class _CartLine extends StatelessWidget {
  final CartItem item;
  final CartService cart;

  const _CartLine({required this.item, required this.cart});

  @override
  Widget build(BuildContext context) {
    final product = item.product;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Miniatura (quadrado oliva enquanto não houver fotos)
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: SizedBox(
            width: 80,
            height: 96,
            child: (product.imageUrl == null || product.imageUrl!.isEmpty)
                ? _placeholder()
                : Image.network(
                    product.imageUrl!,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stack) => _placeholder(),
                  ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      product.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.bege,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  // Botão do caixote: tira a linha toda
                  InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => cart.remove(item),
                    child: const Padding(
                      padding: EdgeInsets.all(4),
                      child: Icon(
                        Icons.delete_outline,
                        size: 20,
                        color: AppColors.bege,
                        semanticLabel: 'Remover',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                'Tamanho: ${item.size}',
                style: const TextStyle(color: AppColors.bege, fontSize: 13),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  _QuantityButton(
                    icon: Icons.remove,
                    tooltip: 'Menos um',
                    onTap: () => cart.decrement(item),
                  ),
                  SizedBox(
                    width: 36,
                    child: Text(
                      '${item.quantity}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.bege,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  _QuantityButton(
                    icon: Icons.add,
                    tooltip: 'Mais um',
                    onTap: item.quantity < CartService.maxQuantity
                        ? () => cart.increment(item)
                        : null,
                  ),
                  const Spacer(),
                  Text(
                    formatEuros(item.total),
                    style: const TextStyle(
                      color: AppColors.bege,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _placeholder() => Container(
        color: AppColors.oliva,
        child: const Center(
          child: Icon(Icons.checkroom, size: 32, color: AppColors.bege),
        ),
      );
}

/// Botão redondo bege com − ou +.
class _QuantityButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;

  const _QuantityButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: onTap == null ? AppColors.oliva : AppColors.bege,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Icon(icon, size: 18, color: AppColors.ameixa),
          ),
        ),
      ),
    );
  }
}
