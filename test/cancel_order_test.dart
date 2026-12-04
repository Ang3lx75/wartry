import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:wartry/main.dart';
import 'package:wartry/models/order.dart';
import 'package:wartry/services/auth_service.dart';
import 'package:wartry/services/cart_service.dart';
import 'package:wartry/services/mock_products.dart';
import 'package:wartry/services/order_service.dart';

const _address = ShippingAddress(
  name: 'Ana',
  street: 'Rua das Flores, 1',
  postalCode: '1000-001',
  city: 'Lisboa',
  phone: '912345678',
);

Future<Order> _placeOrder(LocalOrderService service, String userId) {
  final cart = CartService()..add(mockProducts[0], 'M');
  return service.placeOrder(
    userId: userId,
    items: cart.items,
    address: _address,
  );
}

void main() {
  group('Cliente cancela a encomenda (serviço)', () {
    test('pendente: cancela', () async {
      final service = LocalOrderService();
      final order = await _placeOrder(service, 'cliente');

      await service.cancelOrder(order, 'cliente');

      expect(
        (await service.fetchOrders('cliente')).single.status,
        OrderStatus.cancelada,
      );
    });

    test('já enviada: dá erro e não muda', () async {
      final service = LocalOrderService();
      final order = await _placeOrder(service, 'cliente');
      await service.updateStatus(order, OrderStatus.enviada);

      expect(
        () => service.cancelOrder(order, 'cliente'),
        throwsA(isA<OrderException>()),
      );
      expect(
        (await service.fetchOrders('cliente')).single.status,
        OrderStatus.enviada,
      );
    });

    test('encomenda de outra conta: dá erro', () async {
      final service = LocalOrderService();
      final order = await _placeOrder(service, 'cliente');

      expect(
        () => service.cancelOrder(order, 'intruso'),
        throwsA(isA<OrderException>()),
      );
      expect(
        (await service.fetchOrders('cliente')).single.status,
        OrderStatus.pendente,
      );
    });
  });

  testWidgets('"As minhas encomendas": cancelar pede confirmação', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final auth = LocalAuthService();
    await auth.signUp(
      name: 'Ana',
      email: 'ana@exemplo.pt',
      password: 'segredo123',
    );
    final uid = auth.currentUser!.id;
    final orders = LocalOrderService();
    final order = await _placeOrder(orders, uid);

    await tester.pumpWidget(MyApp(auth: auth, orders: orders));
    await tester.pump();
    await tester.tap(find.text('Perfil'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('As minhas encomendas'));
    await tester.pumpAndSettle();

    // Abre a encomenda
    await tester.tap(find.text('Encomenda ${order.shortId}'));
    await tester.pumpAndSettle();
    expect(find.text('Cancelar encomenda'), findsOneWidget);

    // "Voltar" não muda nada
    await tester.tap(find.text('Cancelar encomenda'));
    await tester.pumpAndSettle();
    expect(find.text('Cancelar a encomenda ${order.shortId}?'), findsOneWidget);
    await tester.tap(find.text('Voltar'));
    await tester.pumpAndSettle();
    expect((await orders.fetchOrders(uid)).single.status, OrderStatus.pendente);

    // Confirmar cancela e o botão desaparece
    await tester.tap(find.text('Cancelar encomenda'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Cancelar encomenda'),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      (await orders.fetchOrders(uid)).single.status,
      OrderStatus.cancelada,
    );
    expect(find.textContaining('Cancelada'), findsOneWidget);
    expect(find.text('Cancelar encomenda'), findsNothing);
  });
}
