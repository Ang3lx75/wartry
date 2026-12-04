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
  group('Estados das encomendas', () {
    test('passos permitidos', () {
      expect(
        OrderStatus.canChange(OrderStatus.pendente, OrderStatus.enviada),
        isTrue,
      );
      expect(
        OrderStatus.canChange(OrderStatus.enviada, OrderStatus.entregue),
        isTrue,
      );
      expect(
        OrderStatus.canChange(OrderStatus.pendente, OrderStatus.entregue),
        isFalse,
      );
      expect(OrderStatus.nextSteps(OrderStatus.entregue), isEmpty);
      expect(OrderStatus.nextSteps(OrderStatus.cancelada), isEmpty);
    });

    test('o administrador vê todas e avança o estado', () async {
      final service = LocalOrderService(adminIds: {'admin'});
      final order = await _placeOrder(service, 'cliente');
      await _placeOrder(service, 'outro');

      expect(await service.isAdmin('admin'), isTrue);
      expect(await service.isAdmin('cliente'), isFalse);
      expect((await service.fetchAllOrders()).length, 2);

      await service.updateStatus(order, OrderStatus.enviada);
      final updated = (await service.fetchOrders('cliente')).single;
      expect(updated.status, OrderStatus.enviada);

      await service.updateStatus(updated, OrderStatus.entregue);
      expect(
        (await service.fetchOrders('cliente')).single.status,
        OrderStatus.entregue,
      );
    });

    test('passo inválido dá erro e não muda nada', () async {
      final service = LocalOrderService();
      final order = await _placeOrder(service, 'cliente');

      expect(
        () => service.updateStatus(order, OrderStatus.entregue),
        throwsA(isA<OrderException>()),
      );
      expect(
        (await service.fetchOrders('cliente')).single.status,
        OrderStatus.pendente,
      );
    });
  });

  group('Ecrã "Gerir encomendas"', () {
    Future<(LocalAuthService, LocalOrderService)> setUp(
      WidgetTester tester, {
      required bool admin,
    }) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      final auth = LocalAuthService();
      await auth.signUp(
        name: 'Rita',
        email: 'rita@exemplo.pt',
        password: 'segredo123',
      );
      final uid = auth.currentUser!.id;
      final orders = LocalOrderService(adminIds: admin ? {uid} : {});
      await _placeOrder(orders, 'cliente1');

      await tester.pumpWidget(MyApp(auth: auth, orders: orders));
      await tester.pump();
      await tester.tap(find.text('Perfil'));
      await tester.pumpAndSettle();
      return (auth, orders);
    }

    testWidgets('cliente normal não vê o botão', (tester) async {
      await setUp(tester, admin: false);
      expect(find.text('As minhas encomendas'), findsOneWidget);
      expect(find.text('Gerir encomendas'), findsNothing);
    });

    testWidgets('administrador marca a encomenda como enviada', (tester) async {
      final (_, orders) = await setUp(tester, admin: true);

      await tester.tap(find.text('Gerir encomendas'));
      await tester.pumpAndSettle();

      // Filtro "Pendentes" com a encomenda do cliente
      expect(find.text('Pendentes (1)'), findsOneWidget);
      expect(find.text('Em preparação'), findsOneWidget);

      await tester.tap(find.text('Marcar como enviada'));
      await tester.pumpAndSettle();

      // Sai dos pendentes e passa para os enviados
      expect(find.text('Pendentes (0)'), findsOneWidget);
      expect(find.text('Enviadas (1)'), findsOneWidget);
      expect(
        (await orders.fetchOrders('cliente1')).single.status,
        OrderStatus.enviada,
      );

      await tester.tap(find.text('Enviadas (1)'));
      await tester.pumpAndSettle();
      expect(find.text('Marcar como entregue'), findsOneWidget);
    });

    testWidgets('cancelar pede confirmação', (tester) async {
      final (_, orders) = await setUp(tester, admin: true);
      await tester.tap(find.text('Gerir encomendas'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      expect(find.text('Cancelar a encomenda #LOCAL1?'), findsOneWidget);

      // "Voltar" não muda nada
      await tester.tap(find.text('Voltar'));
      await tester.pumpAndSettle();
      expect(
        (await orders.fetchOrders('cliente1')).single.status,
        OrderStatus.pendente,
      );

      // Confirmar cancela
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancelar encomenda'));
      await tester.pumpAndSettle();
      expect(
        (await orders.fetchOrders('cliente1')).single.status,
        OrderStatus.cancelada,
      );
      expect(find.text('Pendentes (0)'), findsOneWidget);
    });
  });
}
