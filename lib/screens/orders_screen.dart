import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../models/order.dart';
import '../models/product.dart';
import '../services/order_service.dart' show OrderException;
import '../services/payment_service.dart' show PaymentException;
import '../state/providers.dart';
import '../theme/app_colors.dart';
import 'admin_orders_screen.dart' show orderStatusIcon;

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
                      Icon(
                        Icons.receipt_long_outlined,
                        size: 64,
                        color: AppColors.bege,
                      ),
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
/// Abre para mostrar as peças e a morada; enquanto está pendente,
/// tem o botão "Cancelar encomenda".
class _OrderCard extends ConsumerStatefulWidget {
  final Order order;
  const _OrderCard({required this.order});

  @override
  ConsumerState<_OrderCard> createState() => _OrderCardState();
}

class _OrderCardState extends ConsumerState<_OrderCard> {
  static const TextStyle _textoClaro = TextStyle(color: AppColors.bege);

  bool _busy = false;

  Future<void> _cancel() async {
    final order = widget.order;
    final uid = ref.read(currentUserIdProvider);
    if (uid == null) return;
    final messenger = ScaffoldMessenger.of(context);
    if (!await _confirmCancel()) return;

    setState(() => _busy = true);
    String message;
    try {
      await ref.read(orderServiceProvider).cancelOrder(order, uid);
      message = 'Encomenda ${order.shortId} cancelada.';
    } on OrderException catch (e) {
      message = e.message;
    }
    // Volta a ler a lista (mostra o estado novo, ou o atual se já mudou).
    ref.invalidate(ordersProvider);
    ref.invalidate(allOrdersProvider);
    if (mounted) setState(() => _busy = false);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        backgroundColor: AppColors.oliva,
        content: Text(message, style: _textoClaro),
      ),
    );
  }

  /// Abre outra vez a página de pagamento do Stripe.
  Future<void> _pay() async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    String? error;
    try {
      await ref.read(paymentServiceProvider).payOrder(widget.order);
    } on PaymentException catch (e) {
      error = e.message;
    }
    if (mounted) setState(() => _busy = false);
    if (error == null) return;
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        backgroundColor: AppColors.oliva,
        content: Text(error, style: _textoClaro),
      ),
    );
  }

  Future<bool> _confirmCancel() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.bege,
        title: Text(
          'Cancelar a encomenda ${widget.order.shortId}?',
          style: const TextStyle(color: AppColors.ameixa),
        ),
        content: const Text(
          'Não dá para desfazer. Se mudares de ideias, tens de fazer '
          'uma encomenda nova.',
          style: TextStyle(color: AppColors.ameixa),
        ),
        actions: [
          TextButton(
            style: TextButton.styleFrom(foregroundColor: AppColors.oliva),
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Voltar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.ameixa,
              foregroundColor: AppColors.bege,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Cancelar encomenda'),
          ),
        ],
      ),
    );
    return ok ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    final address = order.address;
    final pieces = order.totalItems == 1
        ? '1 peça'
        : '${order.totalItems} peças';

    return Material(
      color: AppColors.oliva,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        iconColor: AppColors.bege,
        collapsedIconColor: AppColors.bege,
        shape: const Border(),
        collapsedShape: const Border(),
        leading: Icon(orderStatusIcon(order.status), color: AppColors.bege),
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
          Text(order.paymentLabel, style: _textoClaro),
          if (order.awaitingPayment || order.customerCanCancel) ...[
            const SizedBox(height: 12),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 8,
              runSpacing: 8,
              children: [
                if (order.customerCanCancel)
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.bege,
                      side: const BorderSide(color: AppColors.bege),
                    ),
                    onPressed: _busy ? null : _cancel,
                    icon: const Icon(Icons.close),
                    label: const Text('Cancelar encomenda'),
                  ),
                if (order.awaitingPayment &&
                    ref.watch(paymentServiceProvider).available)
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.bege,
                      foregroundColor: AppColors.ameixa,
                    ),
                    onPressed: _busy ? null : _pay,
                    icon: const Icon(Icons.credit_card),
                    label: const Text('Pagar agora'),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
