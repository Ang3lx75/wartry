// O cloud_firestore também tem uma classe `Order`; usamos a nossa.
import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import 'package:flutter/foundation.dart';

import '../models/order.dart';
import 'cart_service.dart';
import 'order_service.dart';

/// Encomendas no Firestore, na coleção `orders` (um documento por encomenda,
/// com o campo `userId`). As regras (`firestore.rules`) só deixam o dono
/// criar e ler as suas, e cancelá-las enquanto estão pendentes. Os administradores (documento `admins/{uid}`, criado
/// à mão na consola) leem todas e mudam o `status`; ninguém as apaga.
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
    return order.copyWith(id: doc.id);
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
      return [for (final doc in snap.docs) _fromDoc(doc)]
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    } catch (e) {
      debugPrint('Falhou ler as encomendas: $e');
      throw const OrderException('Não foi possível carregar as encomendas.');
    }
  }

  @override
  Future<bool> isAdmin(String userId) async {
    try {
      final doc = await _db
          .collection('admins')
          .doc(userId)
          .get()
          .timeout(const Duration(seconds: 10));
      return doc.exists;
    } catch (e) {
      // Sem permissão ou sem internet: não é (ou não se sabe se é) admin.
      debugPrint('Falhou ver se é administrador: $e');
      return false;
    }
  }

  @override
  Future<List<Order>> fetchAllOrders() async {
    try {
      final snap = await _orders.get().timeout(const Duration(seconds: 10));
      return [for (final doc in snap.docs) _fromDoc(doc)]
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    } catch (e) {
      debugPrint('Falhou ler todas as encomendas: $e');
      throw const OrderException('Não foi possível carregar as encomendas.');
    }
  }

  @override
  Future<void> updateStatus(Order order, String status) async {
    checkStatusChange(order.status, status);
    try {
      await _orders
          .doc(order.id)
          .update({'status': status, 'updatedAt': FieldValue.serverTimestamp()})
          .timeout(const Duration(seconds: 15));
    } catch (e) {
      debugPrint('Falhou mudar o estado da encomenda: $e');
      throw const OrderException(
        'Não foi possível mudar o estado. Verifica a internet e tenta outra vez.',
      );
    }
  }

  @override
  Future<void> cancelOrder(Order order, String userId) async {
    checkCustomerCancel(order, userId);
    try {
      await _orders
          .doc(order.id)
          .update({
            'status': OrderStatus.cancelada,
            'updatedAt': FieldValue.serverTimestamp(),
          })
          .timeout(const Duration(seconds: 15));
    } catch (e) {
      debugPrint('Falhou cancelar a encomenda: $e');
      throw const OrderException(
        'Não foi possível cancelar. Pode já ter sido enviada: puxa a lista '
        'para baixo para atualizar e tenta outra vez.',
      );
    }
  }

  Order _fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    return Order.fromMap(
      doc.id,
      data,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}
