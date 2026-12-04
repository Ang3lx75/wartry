import '../models/order.dart';
import 'cart_service.dart';

/// Erro ao fazer ou ler encomendas, com uma mensagem para mostrar ao cliente.
class OrderException implements Exception {
  final String message;
  const OrderException(this.message);

  @override
  String toString() => message;
}

/// Molde: onde se guardam as encomendas (Firestore ou memória).
abstract class OrderService {
  /// Cria uma encomenda com o que está no carrinho. Não esvazia o carrinho
  /// (isso fica para quem chama, só depois de correr bem).
  Future<Order> placeOrder({
    required String userId,
    required List<CartItem> items,
    required ShippingAddress address,
    String paymentMethod = PaymentMethod.naEntrega,
  });

  /// Encomendas de uma conta, da mais recente para a mais antiga.
  Future<List<Order>> fetchOrders(String userId);

  /// Se a conta é de administrador (pode ver e gerir todas as encomendas).
  Future<bool> isAdmin(String userId);

  /// Todas as encomendas da loja (só para administradores).
  Future<List<Order>> fetchAllOrders();

  /// Muda o estado de uma encomenda (só para administradores).
  /// Só aceita os passos de [OrderStatus.nextSteps].
  Future<void> updateStatus(Order order, String status);

  /// O cliente [userId] cancela a sua encomenda (só se estiver pendente).
  Future<void> cancelOrder(Order order, String userId);
}

/// Linhas da encomenda a partir do carrinho (com o preço de agora).
List<OrderLine> orderLinesFromCart(List<CartItem> items) => [
  for (final item in items)
    OrderLine(
      productId: item.product.id,
      name: item.product.name,
      size: item.size,
      quantity: item.quantity,
      unitPrice: item.product.price,
    ),
];

/// Encomendas só na memória (testes e quando não há Firebase).
class LocalOrderService implements OrderService {
  /// Contas que são administradoras (nos testes).
  final Set<String> adminIds;

  LocalOrderService({this.adminIds = const {}});

  final List<Order> _orders = [];
  int _next = 1;

  @override
  Future<Order> placeOrder({
    required String userId,
    required List<CartItem> items,
    required ShippingAddress address,
    String paymentMethod = PaymentMethod.naEntrega,
  }) async {
    if (items.isEmpty) {
      throw const OrderException('O carrinho está vazio.');
    }
    final order = Order(
      id: 'local${_next++}',
      userId: userId,
      lines: orderLinesFromCart(items),
      address: address,
      paymentMethod: paymentMethod,
      status: OrderStatus.pendente,
      createdAt: DateTime.now(),
    );
    _orders.add(order);
    return order;
  }

  @override
  Future<List<Order>> fetchOrders(String userId) async {
    return _orders.where((o) => o.userId == userId).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Future<bool> isAdmin(String userId) async => adminIds.contains(userId);

  @override
  Future<List<Order>> fetchAllOrders() async {
    return List.of(_orders)..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Future<void> updateStatus(Order order, String status) async {
    final i = _orders.indexWhere((o) => o.id == order.id);
    if (i == -1) throw const OrderException('Encomenda não encontrada.');
    checkStatusChange(_orders[i].status, status);
    _orders[i] = _orders[i].copyWith(status: status);
  }

  @override
  Future<void> cancelOrder(Order order, String userId) async {
    final i = _orders.indexWhere((o) => o.id == order.id);
    if (i == -1) throw const OrderException('Encomenda não encontrada.');
    checkCustomerCancel(_orders[i], userId);
    _orders[i] = _orders[i].copyWith(status: OrderStatus.cancelada);
  }
}

/// Lança [OrderException] se o cliente [userId] não puder cancelar [order].
void checkCustomerCancel(Order order, String userId) {
  if (order.userId != userId) {
    throw const OrderException('Esta encomenda não é tua.');
  }
  if (!OrderStatus.customerCanCancel(order.status)) {
    throw OrderException(
      'Uma encomenda "${OrderStatus.label(order.status)}" já não pode ser '
      'cancelada.',
    );
  }
  if (order.paid) {
    throw const OrderException(
      'Esta encomenda já está paga. Fala connosco para a cancelar.',
    );
  }
}

/// Lança [OrderException] se não se puder passar de [from] para [to].
void checkStatusChange(String from, String to) {
  if (!OrderStatus.canChange(from, to)) {
    throw OrderException(
      'Uma encomenda "${OrderStatus.label(from)}" não pode passar a '
      '"${OrderStatus.label(to)}".',
    );
  }
}
