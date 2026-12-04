import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../models/order.dart';
import '../models/product.dart';
import '../services/order_service.dart';
import '../state/providers.dart';
import '../theme/app_colors.dart';
import '../widgets/animations.dart';

/// Ícone de cada estado (usado aqui e em "As minhas encomendas").
IconData orderStatusIcon(String status) => switch (status) {
  OrderStatus.pendente => Icons.inventory_2_outlined,
  OrderStatus.enviada => Icons.local_shipping_outlined,
  OrderStatus.entregue => Icons.check_circle_outline,
  OrderStatus.cancelada => Icons.cancel_outlined,
  _ => Icons.help_outline,
};

/// Ecrã "Gerir encomendas" (só administradores): todas as encomendas da
/// loja, filtradas por estado, com botões para as avançar.
class AdminOrdersScreen extends ConsumerStatefulWidget {
  const AdminOrdersScreen({super.key});

  @override
  ConsumerState<AdminOrdersScreen> createState() => _AdminOrdersScreenState();
}

class _AdminOrdersScreenState extends ConsumerState<AdminOrdersScreen> {
  static const TextStyle _textoClaro = TextStyle(color: AppColors.bege);

  /// Estado escolhido no filtro (null = todas).
  String? _filter = OrderStatus.pendente;

  /// Encomenda a ser atualizada agora (desativa os botões dela).
  String? _busyId;

  Future<void> _change(Order order, String status) async {
    final messenger = ScaffoldMessenger.of(context);

    if (status == OrderStatus.cancelada && !await _confirmCancel(order)) {
      return;
    }

    setState(() => _busyId = order.id);
    try {
      await ref.read(orderServiceProvider).updateStatus(order, status);
      ref.invalidate(allOrdersProvider);
      ref.invalidate(ordersProvider); // se for uma encomenda do próprio admin
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          backgroundColor: AppColors.oliva,
          content: Text(
            'Encomenda ${order.shortId}: ${OrderStatus.label(status)}.',
            style: _textoClaro,
          ),
        ),
      );
    } on OrderException catch (e) {
      messenger.showSnackBar(
        SnackBar(
          backgroundColor: AppColors.oliva,
          content: Text(e.message, style: _textoClaro),
        ),
      );
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<bool> _confirmCancel(Order order) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.bege,
        title: Text(
          'Cancelar a encomenda ${order.shortId}?',
          style: const TextStyle(color: AppColors.ameixa),
        ),
        content: Text(
          'O cliente vai vê-la como "Cancelada". Não dá para desfazer.',
          style: const TextStyle(color: AppColors.ameixa),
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
    final orders = ref.watch(allOrdersProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Gerir encomendas')),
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
                  onPressed: () => ref.invalidate(allOrdersProvider),
                  child: const Text('Tentar outra vez'),
                ),
              ],
            ),
          ),
        ),
        data: (all) {
          final shown = _filter == null
              ? all
              : all.where((o) => o.status == _filter).toList();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildFilters(all),
              Expanded(
                child: RefreshIndicator(
                  color: AppColors.ameixa,
                  backgroundColor: AppColors.bege,
                  onRefresh: () => ref.refresh(allOrdersProvider.future),
                  child: shown.isEmpty
                      ? ListView(
                          // ListView para o "puxar para atualizar" funcionar
                          children: const [
                            SizedBox(height: 80),
                            Icon(
                              Icons.inbox_outlined,
                              size: 64,
                              color: AppColors.bege,
                            ),
                            SizedBox(height: 12),
                            Text(
                              'Não há encomendas aqui.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: AppColors.bege,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        )
                      : ListView.separated(
                          key: ValueKey(_filter),
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                          itemCount: shown.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, i) => FadeSlideIn(
                            index: i,
                            child: _AdminOrderCard(
                              order: shown[i],
                              busy: _busyId == shown[i].id,
                              onChange: (status) => _change(shown[i], status),
                            ),
                          ),
                        ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  /// Chips de filtro com o número de encomendas em cada estado.
  Widget _buildFilters(List<Order> all) {
    int count(String status) => all.where((o) => o.status == status).length;
    final options = <(String?, String)>[
      for (final s in OrderStatus.all)
        (s, '${OrderStatus.filterLabel(s)} (${count(s)})'),
      (null, 'Todas (${all.length})'),
    ];
    return SizedBox(
      height: 56,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        itemCount: options.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final (status, label) = options[i];
          final selected = _filter == status;
          return PressScale(
            child: ChoiceChip(
              label: Text(label),
              selected: selected,
              backgroundColor: AppColors.bege,
              selectedColor: AppColors.oliva,
              showCheckmark: false,
              side: BorderSide.none,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              labelStyle: TextStyle(
                color: selected ? AppColors.bege : AppColors.ameixa,
              ),
              onSelected: (_) => setState(() => _filter = status),
            ),
          );
        },
      ),
    );
  }
}

/// Cartão de uma encomenda para o administrador: cliente, peças, morada,
/// estado e botões para o mudar.
class _AdminOrderCard extends StatelessWidget {
  final Order order;
  final bool busy;
  final ValueChanged<String> onChange;

  const _AdminOrderCard({
    required this.order,
    required this.busy,
    required this.onChange,
  });

  static const TextStyle _textoClaro = TextStyle(color: AppColors.bege);

  @override
  Widget build(BuildContext context) {
    final address = order.address;
    final steps = OrderStatus.nextSteps(order.status);

    return Material(
      color: AppColors.oliva,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Encomenda ${order.shortId}',
                    style: const TextStyle(
                      color: AppColors.bege,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                _StatusPill(status: order.status),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${order.formattedDate} · ${order.formattedTotal} · '
              '${order.paymentLabel}',
              style: _textoClaro,
            ),
            const Divider(color: AppColors.bege, height: 20),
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
            const Divider(color: AppColors.bege, height: 20),
            Text(
              '${address.name} · ${address.phone}\n${address.street}\n'
              '${address.postalCode} ${address.city}',
              style: _textoClaro,
            ),
            if (steps.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final status in steps)
                    status == OrderStatus.cancelada
                        ? TextButton(
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.bege,
                            ),
                            onPressed: busy ? null : () => onChange(status),
                            child: Text(OrderStatus.actionLabel(status)),
                          )
                        : PressScale(
                            child: FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.bege,
                                foregroundColor: AppColors.ameixa,
                                disabledBackgroundColor: AppColors.bege,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              icon: busy
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: AppColors.ameixa,
                                      ),
                                    )
                                  : Icon(orderStatusIcon(status)),
                              label: Text(OrderStatus.actionLabel(status)),
                              onPressed: busy ? null : () => onChange(status),
                            ),
                          ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Etiqueta pequena com o ícone e o nome do estado.
class _StatusPill extends StatelessWidget {
  final String status;
  const _StatusPill({required this.status});

  @override
  Widget build(BuildContext context) {
    final active =
        status == OrderStatus.pendente || status == OrderStatus.enviada;
    final fg = active ? AppColors.ameixa : AppColors.bege;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: active ? AppColors.bege : AppColors.ameixa,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(orderStatusIcon(status), size: 16, color: fg),
          const SizedBox(width: 4),
          Text(
            OrderStatus.label(status),
            style: TextStyle(
              color: fg,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
