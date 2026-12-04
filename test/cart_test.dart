import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:wartry/main.dart';
import 'package:wartry/services/cart_service.dart';
import 'package:wartry/services/mock_products.dart';

/// Abre a app num ecrã do tamanho de um telemóvel (360 x 780).
Future<void> pumpApp(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const MyApp());
  await tester.pump(); // deixa os produtos carregarem
}

/// Abre o detalhe da T-shirt Oversize Preta (19,90 €) e escolhe um tamanho.
Future<void> openTshirtWithSize(WidgetTester tester, String size) async {
  await tester.tap(find.text('T-shirt Oversize Preta'));
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(ChoiceChip, size));
  await tester.pump();
}

Finder badgeWith(String text) =>
    find.descendant(of: find.byType(Badge), matching: find.text(text));

void main() {
  group('Serviço do carrinho (CartService)', () {
    final tshirt = mockProducts[0]; // 19,90 €
    final hoodie = mockProducts[2]; // 39,90 €

    test('mesmo produto e tamanho junta na mesma linha', () {
      final cart = CartService();
      cart.add(tshirt, 'M');
      cart.add(tshirt, 'M');
      expect(cart.items.length, 1);
      expect(cart.totalItems, 2);
    });

    test('tamanhos diferentes ficam em linhas diferentes', () {
      final cart = CartService();
      cart.add(tshirt, 'M');
      cart.add(tshirt, 'L');
      expect(cart.items.length, 2);
    });

    test('total em euros', () {
      final cart = CartService();
      cart.add(tshirt, 'M');
      cart.add(tshirt, 'M');
      cart.add(hoodie, 'L');
      expect(cart.formattedTotal, '79,70 €');
    });

    test('tirar a última unidade remove a linha', () {
      final cart = CartService();
      cart.add(tshirt, 'M');
      cart.decrement(cart.items.first);
      expect(cart.isEmpty, isTrue);
    });

    test('não passa do máximo de unidades', () {
      final cart = CartService();
      for (var i = 0; i < 15; i++) {
        cart.add(tshirt, 'M');
      }
      expect(cart.totalItems, CartService.maxQuantity);
    });

    test('guarda e restaura o carrinho (toEntries/restore)', () {
      final cart = CartService();
      cart.add(tshirt, 'M');
      cart.add(tshirt, 'M');
      cart.add(hoodie, 'L');

      final restored = CartService()..restore(mockProducts, cart.toEntries());
      expect(restored.items.length, 2);
      expect(restored.totalItems, 3);
    });

    test('ignora produtos que já não existem ao restaurar', () {
      final cart = CartService()
        ..restore(mockProducts, [
          {'productId': 'nao-existe', 'size': 'M', 'quantity': 1},
        ]);
      expect(cart.isEmpty, isTrue);
    });
  });

  testWidgets('Carrinho vazio mostra mensagem', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Carrinho'));
    await tester.pump();
    expect(find.text('O teu carrinho está vazio.'), findsOneWidget);
    expect(find.byType(Badge), findsWidgets);
    expect(badgeWith('0'), findsNothing);
  });

  testWidgets('Adicionar, mudar quantidade e remover', (tester) async {
    await pumpApp(tester);
    await openTshirtWithSize(tester, 'M');

    // Adiciona duas vezes
    await tester.tap(find.text('Adicionar ao carrinho'));
    await tester.pump();
    await tester.tap(find.text('Adicionar ao carrinho'));
    await tester.pumpAndSettle();

    // "Ver carrinho" na mensagem leva ao separador Carrinho
    await tester.tap(find.text('Ver carrinho'));
    await tester.pumpAndSettle();

    expect(find.text('2 peças'), findsOneWidget);
    expect(find.text('Tamanho: M'), findsOneWidget);
    expect(find.text('39,80 €'), findsNWidgets(2)); // linha + total
    expect(badgeWith('2'), findsWidgets);

    // Menos um
    await tester.tap(find.byTooltip('Menos um'));
    await tester.pump();
    expect(find.text('1 peça'), findsOneWidget);
    expect(find.text('19,90 €'), findsNWidgets(2));

    // Caixote: carrinho fica vazio e o contador desaparece
    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pump();
    expect(find.text('O teu carrinho está vazio.'), findsOneWidget);
    expect(badgeWith('1'), findsNothing);
  });

  testWidgets('"Ver carrinho" funciona depois de sair do detalhe', (
    tester,
  ) async {
    await pumpApp(tester);
    await openTshirtWithSize(tester, 'S');
    await tester.tap(find.text('Adicionar ao carrinho'));
    await tester.pumpAndSettle();

    // Volta ao Início com a mensagem ainda no ecrã e toca nela
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ver carrinho'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Tamanho: S'), findsOneWidget);
  });

  testWidgets('Finalizar sem conta pede para entrar', (tester) async {
    await pumpApp(tester);
    await openTshirtWithSize(tester, 'L');
    await tester.tap(find.text('Adicionar ao carrinho'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Carrinho'));
    await tester.pump();

    // Espera a mensagem "adicionado" desaparecer (dura 4 segundos)
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Entrar para finalizar'));
    await tester.pumpAndSettle();
    expect(find.text('Bem-vindo de volta à Wartry.'), findsOneWidget);
  });
}
