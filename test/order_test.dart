import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:wartry/main.dart';
import 'package:wartry/models/order.dart';
import 'package:wartry/screens/checkout_screen.dart';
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

void main() {
  group('Serviço de encomendas (LocalOrderService)', () {
    test('cria a encomenda com as linhas e o total do carrinho', () async {
      final cart = CartService()
        ..add(mockProducts[0], 'M') // 19,90 €
        ..add(mockProducts[0], 'M')
        ..add(mockProducts[2], 'L'); // 39,90 €
      final service = LocalOrderService();

      final order = await service.placeOrder(
        userId: 'u1',
        items: cart.items,
        address: _address,
      );

      expect(order.lines.length, 2);
      expect(order.totalItems, 3);
      expect(order.formattedTotal, '79,70 €');
      expect(order.status, OrderStatus.pendente);
    });

    test('carrinho vazio dá erro', () async {
      expect(
        () => LocalOrderService().placeOrder(
          userId: 'u1',
          items: const [],
          address: _address,
        ),
        throwsA(isA<OrderException>()),
      );
    });

    test('cada conta só vê as suas encomendas', () async {
      final cart = CartService()..add(mockProducts[0], 'M');
      final service = LocalOrderService();
      await service.placeOrder(
        userId: 'u1',
        items: cart.items,
        address: _address,
      );
      await service.placeOrder(
        userId: 'u2',
        items: cart.items,
        address: _address,
      );

      expect((await service.fetchOrders('u1')).length, 1);
      expect((await service.fetchOrders('u3')), isEmpty);
    });

    test('toMap / fromMap mantém os dados', () async {
      final cart = CartService()..add(mockProducts[0], 'S');
      final order = await LocalOrderService().placeOrder(
        userId: 'u1',
        items: cart.items,
        address: _address,
      );
      final copy = Order.fromMap(
        'x',
        order.toMap(),
        createdAt: order.createdAt,
      );

      expect(copy.userId, 'u1');
      expect(copy.lines.single.name, mockProducts[0].name);
      expect(copy.address.postalCode, '1000-001');
      expect(copy.formattedTotal, order.formattedTotal);
    });
  });

  testWidgets('Finalizar compra cria a encomenda e esvazia o carrinho', (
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
    final orders = LocalOrderService();
    await tester.pumpWidget(MyApp(auth: auth, orders: orders));
    await tester.pump();

    // Adiciona a T-shirt (M) ao carrinho
    await tester.tap(find.text('T-shirt Oversize Preta'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'M'));
    await tester.pump();
    await tester.tap(find.text('Adicionar ao carrinho'));
    await tester.pump();
    await tester.pageBack();
    await tester.pumpAndSettle();

    // Vai ao carrinho e finaliza
    await tester.tap(find.text('Carrinho'));
    await tester.pump();
    // Espera a mensagem "adicionado" desaparecer (tapa o botão)
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Finalizar compra'));
    await tester.pumpAndSettle();
    expect(find.text('Morada de entrega'), findsOneWidget);
    final checkoutList = find
        .descendant(
          of: find.byType(CheckoutScreen),
          matching: find.byType(Scrollable),
        )
        .first;

    // Sem preencher: não deixa avançar
    await tester.scrollUntilVisible(
      find.text('Confirmar encomenda'),
      200,
      scrollable: checkoutList,
    );
    await tester.tap(find.text('Confirmar encomenda'));
    await tester.pumpAndSettle();
    expect(find.text('Campo obrigatório.'), findsWidgets);
    expect(await orders.fetchOrders(auth.currentUser!.id), isEmpty);

    // Preenche a morada (o nome já vem da conta)
    await tester.drag(checkoutList, const Offset(0, 2000));
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(1), 'Rua das Flores, 1');
    await tester.enterText(fields.at(2), '1000-001');
    await tester.enterText(fields.at(3), 'Lisboa');
    await tester.enterText(fields.at(4), '912 345 678');
    await tester.scrollUntilVisible(
      find.text('Confirmar encomenda'),
      200,
      scrollable: checkoutList,
    );
    await tester.tap(find.text('Confirmar encomenda'));
    await tester.pumpAndSettle();

    expect(find.text('Encomenda feita!'), findsOneWidget);
    final saved = await orders.fetchOrders(auth.currentUser!.id);
    expect(saved.single.formattedTotal, '19,90 €');
    expect(saved.single.address.city, 'Lisboa');

    // A lista de encomendas mostra-a
    await tester.tap(find.text('Ver as minhas encomendas'));
    await tester.pumpAndSettle();
    expect(find.text('Encomenda ${saved.single.shortId}'), findsOneWidget);

    // Volta ao início: o carrinho ficou vazio
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('O teu carrinho está vazio.'), findsOneWidget);
  });
}
