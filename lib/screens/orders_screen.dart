import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../models/order.dart';
import '../models/product.dart';
import '../state/providers.dart';
import '../theme/app_colors.dart';

/// Ecrã "As minhas encomendas": lista das encomendas da conta,
/// da mais recente para a mais antiga. Tocar numa abre o detalhe.
class OrdersScreen extends ConsumerWidget {
  const OrdersScreen({super.key});

  static const TextStyle _textoClaro = TextStyle(color: AppColors.bege);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orders = ref.watch(ordersProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('As minhas encomendas')),
      body: orders.when(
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
                  onPressed: () => ref.invalidate(ordersProvider),
                  child: const Text('Tentar outra vez'),
                ),
              ],
            ),
          ),
        ),
        data: (list) => list.isEmpty
            ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.receipt_long_outlined,
                          size: 64, color: AppColors.bege),
                      SizedBox(height: 16),
                      Text(
                        'Ainda não fizeste nenhuma encomenda.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.bege,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            : RefreshIndicator(
                color: AppColors.ameixa,
                backgroundColor: AppColors.bege,
                onRefresh: () => ref.refresh(ordersProvider.future),
                child: ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: list.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, i) => _OrderCard(order: list[i]),
                ),
              ),
      ),
    );
  }
}

/// Cartão de uma encomenda: número, data, estado e total.
/// Abre para mostrar as peças e a morada.
class _OrderCard extends StatelessWidget {
  final Order order;
  const _OrderCard({required this.order});

  static const TextStyle _textoClaro = TextStyle(color: AppColors.bege);

  @override
  Widget build(BuildContext context) {
    final address = order.address;
    final pieces = order.totalItems == 1 ? '1 peça' : '${order.totalItems} peças';

    return Material(
      color: AppColors.oliva,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        iconColor: AppColors.bege,
        collapsedIconColor: AppColors.bege,
        shape: const Border(),
        collapsedShape: const Border(),
        title: Text(
          'Encomenda ${order.shortId}',
          style: const TextStyle(
            color: AppColors.bege,
            fontWeight: FontWeight.w800,
          ),
        ),
        subtitle: Text(
          '${order.formattedDate} · $pieces · ${order.formattedTotal}\n'
          '${OrderStatus.label(order.status)}',
          style: _textoClaro,
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final line in order.lines)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${line.quantity}× ${line.name} (${line.size})',
                      style: _textoClaro,
                    ),
                  ),
                  Text(formatEuros(line.total), style: _textoClaro),
                ],
              ),
            ),
          const Divider(color: AppColors.bege),
          Text(
            '${address.name}\n${address.street}\n'
            '${address.postalCode} ${address.city}\n${address.phone}',
            style: _textoClaro,
          ),
          const SizedBox(height: 8),
          Text(PaymentMethod.label(order.paymentMethod), style: _textoClaro),
        ],
      ),
    );
  }
}
