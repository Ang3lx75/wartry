// O cloud_firestore também tem uma classe `Order`; usamos a nossa.
import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import 'package:flutter/foundation.dart';

import '../models/order.dart';
import 'cart_service.dart';
import 'order_service.dart';

/// Encomendas no Firestore, na coleção `orders` (um documento por encomenda,
/// com o campo `userId`). As regras (`firestore.rules`) só deixam o dono
/// criar e ler as suas; ninguém as altera nem apaga a partir da app.
class FirestoreOrderService implements OrderService {
  final FirebaseFirestore _db;

  FirestoreOrderService({FirebaseFirestore? db})
      : _db = db ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _orders =>
      _db.collection('orders');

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
      id: '',
      userId: userId,
      lines: orderLinesFromCart(items),
      address: address,
      paymentMethod: paymentMethod,
      status: OrderStatus.pendente,
      createdAt: DateTime.now(),
    );
    final doc = _orders.doc();
    try {
      // Ao contrário do carrinho, aqui espera-se pela confirmação do
      // servidor: o cliente tem de saber se a encomenda ficou mesmo feita.
      await doc
          .set({...order.toMap(), 'createdAt': FieldValue.serverTimestamp()})
          .timeout(const Duration(seconds: 15));
    } catch (e) {
      debugPrint('Falhou criar a encomenda: $e');
      throw const OrderException(
        'Não foi possível fazer a encomenda. Verifica a internet e tenta outra vez.',
      );
    }
    return Order(
      id: doc.id,
      userId: order.userId,
      lines: order.lines,
      address: order.address,
      paymentMethod: order.paymentMethod,
      status: order.status,
      createdAt: order.createdAt,
    );
  }

  @override
  Future<List<Order>> fetchOrders(String userId) async {
    try {
      // Só o filtro por `userId` (as regras exigem-no). A ordem faz-se aqui,
      // para não ser preciso criar um índice composto na consola.
      final snap = await _orders
          .where('userId', isEqualTo: userId)
          .get()
          .timeout(const Duration(seconds: 10));
      return [
        for (final doc in snap.docs)
          Order.fromMap(
            doc.id,
            doc.data(),
            createdAt:
                (doc.data()['createdAt'] as Timestamp?)?.toDate() ??
                DateTime.now(),
          ),
      ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    } catch (e) {
      debugPrint('Falhou ler as encomendas: $e');
      throw const OrderException('Não foi possível carregar as encomendas.');
    }
  }
}
