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
}
