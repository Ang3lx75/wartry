import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'package:wartry/main.dart';
import 'package:wartry/models/order.dart';
import 'package:wartry/screens/checkout_screen.dart';
import 'package:wartry/services/auth_service.dart';
import 'package:wartry/services/cart_service.dart';
import 'package:wartry/services/mock_products.dart';
import 'package:wartry/services/order_service.dart';
import 'package:wartry/services/payment_service.dart';

const _address = ShippingAddress(
  name: 'Ana',
  street: 'Rua das Flores, 1',
  postalCode: '1000-001',
  city: 'Lisboa',
  phone: '912345678',
);

Future<Order> _online(LocalOrderService service) => service.placeOrder(
  userId: 'u1',
  items: (CartService()..add(mockProducts[0], 'M')).items,
  address: _address,
  paymentMethod: PaymentMethod.online,
);

void main() {
  group('Encomenda paga online', () {
    test('começa por pagar e mostra "Pagar agora"', () async {
      final order = await _online(LocalOrderService());
      expect(order.paid, isFalse);
      expect(order.awaitingPayment, isTrue);
      expect(order.paymentLabel, 'Cartão ou MB WAY (online) · Por pagar');
      expect(order.toMap()['paid'], isFalse);
    });

    test('lê `paid` do Firestore', () async {
      final order = await _online(LocalOrderService());
      final copy = Order.fromMap('abc', {
        ...order.toMap(),
        'paid': true,
      }, createdAt: order.createdAt);
      expect(copy.paid, isTrue);
      expect(copy.awaitingPayment, isFalse);
      expect(copy.paymentLabel, 'Cartão ou MB WAY (online) · Paga');
    });

    test('na entrega nunca pede pagamento online', () async {
      final order = await LocalOrderService().placeOrder(
        userId: 'u1',
        items: (CartService()..add(mockProducts[0], 'M')).items,
        address: _address,
      );
      expect(order.awaitingPayment, isFalse);
      expect(order.paymentLabel, 'Pagamento na entrega');
    });

    test('o cliente não cancela uma encomenda já paga', () {
      final paid = Order(
        id: 'x',
        userId: 'u1',
        lines: const [],
        address: _address,
        paymentMethod: PaymentMethod.online,
        status: OrderStatus.pendente,
        createdAt: DateTime(2026, 12, 4),
        paid: true,
      );
      expect(paid.customerCanCancel, isFalse);
      expect(
        () => checkCustomerCancel(paid, 'u1'),
        throwsA(isA<OrderException>()),
      );
    });

    test('servidor manda o token e mostra o erro dele ao cliente', () async {
      final order = await _online(LocalOrderService());
      late http.Request sent;
      final service = StripePaymentService(
        idToken: () async => 'token-da-ana',
        client: MockClient((request) async {
          sent = request;
          return http.Response(
            jsonEncode({'error': 'Esta encomenda já está paga.'}),
            409,
          );
        }),
      );
      await expectLater(
        service.payOrder(order),
        throwsA(
          isA<PaymentException>().having(
            (e) => e.message,
            'message',
            'Esta encomenda já está paga.',
          ),
        ),
      );
      expect(sent.url.toString(), '$paymentsServer/api/checkout');
      expect(sent.headers['Authorization'], 'Bearer token-da-ana');
      expect(jsonDecode(sent.body), {'orderId': order.id});
    });

    test('sem sessão nem chega a chamar o servidor', () async {
      final order = await _online(LocalOrderService());
      var calls = 0;
      final service = StripePaymentService(
        idToken: () async => null,
        client: MockClient((_) async {
          calls++;
          return http.Response('{}', 200);
        }),
      );
      await expectLater(
        service.payOrder(order),
        throwsA(isA<PaymentException>()),
      );
      expect(calls, 0);
    });

    test('sem Firebase não há pagamentos online', () async {
      final order = await _online(LocalOrderService());
      expect(
        () => LocalPaymentService().payOrder(order),
        throwsA(isA<PaymentException>()),
      );
    });
  });

  testWidgets('Escolher "cartão ou MB WAY" grava online e abre o pagamento', (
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
    final payments = LocalPaymentService(available: true);
    await tester.pumpWidget(
      MyApp(auth: auth, orders: orders, payments: payments),
    );
    await tester.pump();

    await tester.tap(find.text('T-shirt Oversize Preta'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'M'));
    await tester.pump();
    await tester.tap(find.text('Adicionar ao carrinho'));
    await tester.pump();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Carrinho'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Finalizar compra'));
    await tester.pumpAndSettle();

    final checkoutList = find
        .descendant(
          of: find.byType(CheckoutScreen),
          matching: find.byType(Scrollable),
        )
        .first;
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(1), 'Rua das Flores, 1');
    await tester.enterText(fields.at(2), '1000-001');
    await tester.enterText(fields.at(3), 'Lisboa');
    await tester.enterText(fields.at(4), '912 345 678');

    final online = find.byKey(const ValueKey('pagamento-online'));
    await tester.scrollUntilVisible(online, 200, scrollable: checkoutList);
    await tester.tap(online);
    await tester.pump();
    await tester.scrollUntilVisible(
      find.text('Encomendar e pagar'),
      200,
      scrollable: checkoutList,
    );
    await tester.tap(find.text('Encomendar e pagar'));
    await tester.pumpAndSettle();

    expect(find.text('Encomenda feita!'), findsOneWidget);
    final saved = (await orders.fetchOrders(auth.currentUser!.id)).single;
    expect(saved.paymentMethod, PaymentMethod.online);
    expect(saved.paid, isFalse);
    expect(payments.requested, [saved.id]);
  });
}
