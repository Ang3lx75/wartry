import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../models/order.dart';
import '../models/product.dart';
import '../services/order_service.dart';
import '../state/providers.dart';
import '../theme/app_colors.dart';
import '../widgets/app_text_field.dart';
import 'orders_screen.dart';

/// Ecrã "Finalizar compra": morada de entrega, forma de pagamento,
/// resumo do carrinho e botão para confirmar a encomenda.
class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key});

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  static const TextStyle _textoClaro = TextStyle(color: AppColors.bege);
  static const TextStyle _titulo = TextStyle(
    color: AppColors.bege,
    fontSize: 18,
    fontWeight: FontWeight.w800,
  );

  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(
    text: ref.read(authServiceProvider).currentUser?.name ?? '',
  );
  final _street = TextEditingController();
  final _postalCode = TextEditingController();
  final _city = TextEditingController();
  final _phone = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _street.dispose();
    _postalCode.dispose();
    _city.dispose();
    _phone.dispose();
    super.dispose();
  }

  static String? _required(String? v) =>
      (v == null || v.trim().isEmpty) ? 'Campo obrigatório.' : null;

  /// Código postal português: 1234-567.
  static String? _validatePostalCode(String? v) {
    if (_required(v) != null) return 'Campo obrigatório.';
    return RegExp(r'^\d{4}-\d{3}$').hasMatch(v!.trim())
        ? null
        : 'Usa o formato 1234-567.';
  }

  /// Telemóvel com 9 algarismos (espaços e +351 são aceites).
  static String? _validatePhone(String? v) {
    if (_required(v) != null) return 'Campo obrigatório.';
    var digits = v!.replaceAll(RegExp(r'[\s-]'), '');
    if (digits.startsWith('+351')) digits = digits.substring(4);
    return RegExp(r'^\d{9}$').hasMatch(digits)
        ? null
        : 'Escreve um número com 9 algarismos.';
  }

  Future<void> _confirm() async {
    setState(() => _error = null);
    if (!_formKey.currentState!.validate()) return;

    final user = ref.read(authServiceProvider).currentUser;
    final cart = ref.read(cartProvider);
    if (user == null) {
      setState(() => _error = 'Tens de entrar na tua conta para encomendar.');
      return;
    }

    setState(() => _loading = true);
    try {
      final order = await ref.read(orderServiceProvider).placeOrder(
            userId: user.id,
            items: cart.items,
            address: ShippingAddress(
              name: _name.text.trim(),
              street: _street.text.trim(),
              postalCode: _postalCode.text.trim(),
              city: _city.text.trim(),
              phone: _phone.text.trim(),
            ),
          );
      // Só depois de a encomenda ficar feita é que o carrinho se esvazia.
      cart.clear();
      ref.invalidate(ordersProvider);
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => OrderPlacedScreen(order: order)),
      );
    } on OrderException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Finalizar compra')),
      body: ListenableBuilder(
        listenable: cart,
        builder: (context, _) => Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
            children: [
              const Text('Morada de entrega', style: _titulo),
              const SizedBox(height: 12),
              _field('Nome', Icons.person_outline, _name, _required),
              _field('Morada (rua, número, andar)', Icons.home_outlined,
                  _street, _required),
              _field('Código postal', Icons.markunread_mailbox_outlined,
                  _postalCode, _validatePostalCode,
                  keyboardType: TextInputType.datetime),
              _field('Localidade', Icons.location_city_outlined, _city,
                  _required),
              _field('Telemóvel', Icons.phone_outlined, _phone, _validatePhone,
                  keyboardType: TextInputType.phone, last: true),
              const SizedBox(height: 12),
              const Text('Pagamento', style: _titulo),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.oliva,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.payments_outlined, color: AppColors.bege),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Pagamento na entrega (dinheiro ou MB Way ao estafeta).',
                        style: _textoClaro,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              const Text('Resumo', style: _titulo),
              const SizedBox(height: 8),
              for (final item in cart.items)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${item.quantity}× ${item.product.name} (${item.size})',
                          style: _textoClaro,
                        ),
                      ),
                      Text(formatEuros(item.total), style: _textoClaro),
                    ],
                  ),
                ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Divider(color: AppColors.bege),
              ),
              const Row(
                children: [
                  Expanded(child: Text('Envio', style: _textoClaro)),
                  Text('Grátis', style: _textoClaro),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  const Expanded(child: Text('Total', style: _titulo)),
                  Text(cart.formattedTotal, style: _titulo),
                ],
              ),
              if (_error != null) ...[
                const SizedBox(height: 16),
                Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.bege,
                    fontWeight: FontWeight.w700,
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
                  textStyle: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                onPressed: (_loading || cart.isEmpty) ? null : _confirm,
                child: _loading
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: AppColors.ameixa,
                        ),
                      )
                    : const Text('Confirmar encomenda'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field(
    String label,
    IconData icon,
    TextEditingController controller,
    String? Function(String?) validator, {
    TextInputType? keyboardType,
    bool last = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppTextField(
        label: label,
        icon: icon,
        controller: controller,
        validator: validator,
        keyboardType: keyboardType,
        textInputAction: last ? TextInputAction.done : TextInputAction.next,
      ),
    );
  }
}

/// Ecrã de "Encomenda feita!" depois de confirmar.
class OrderPlacedScreen extends StatelessWidget {
  final Order order;
  const OrderPlacedScreen({super.key, required this.order});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(automaticallyImplyLeading: false),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.check_circle_outline,
                  size: 72, color: AppColors.bege),
              const SizedBox(height: 16),
              const Text(
                'Encomenda feita!',
                style: TextStyle(
                  color: AppColors.bege,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Encomenda ${order.shortId} · ${order.formattedTotal}\n'
                'Vais pagar na entrega. Podes acompanhá-la no teu perfil.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.bege),
              ),
              const SizedBox(height: 28),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.bege,
                  foregroundColor: AppColors.ameixa,
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () => Navigator.of(context).pushReplacement(
                  MaterialPageRoute(builder: (_) => const OrdersScreen()),
                ),
                child: const Text('Ver as minhas encomendas'),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.bege,
                  side: const BorderSide(color: AppColors.bege, width: 1.5),
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Continuar a comprar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
