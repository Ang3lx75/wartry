import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:wartry/main.dart';
import 'package:wartry/models/product.dart';
import 'package:wartry/services/auth_service.dart';
import 'package:wartry/services/order_service.dart';
import 'package:wartry/services/product_service.dart';

void main() {
  group('Ajudas para o formulário', () {
    test('parseEuros aceita vírgula, ponto e €', () {
      expect(parseEuros('19,90'), 19.9);
      expect(parseEuros('29.9'), 29.9);
      expect(parseEuros(' 30 € '), 30.0);
      expect(parseEuros('abc'), isNull);
      expect(parseEuros('0'), isNull);
      expect(parseEuros('-5'), isNull);
    });

    test('parseSizes separa por vírgulas e tira repetidos', () {
      expect(parseSizes('S, M ,L,, M'), ['S', 'M', 'L']);
      expect(parseSizes('  '), isEmpty);
    });

    test('nextProductId usa o maior id numérico', () {
      const p = Product(id: '', name: '', category: '', price: 1, sizes: []);
      expect(
        nextProductId([p.copyWith(id: '2'), p.copyWith(id: '10'), p]),
        '11',
      );
      expect(nextProductId(const []), '1');
    });

    test('descrição e "escondido" vão e voltam do Firestore', () {
      const original = Product(
        id: '1',
        name: 'Boné',
        category: 'Acessórios',
        price: 12.9,
        sizes: ['Único'],
        description: 'Algodão',
        hidden: true,
      );
      final copia = Product.fromMap('1', original.toMap());
      expect(copia.description, 'Algodão');
      expect(copia.hidden, isTrue);
      // Produtos antigos sem estes campos: visíveis e sem descrição
      final antigo = Product.fromMap('2', {'name': 'X'});
      expect(antigo.description, '');
      expect(antigo.hidden, isFalse);
    });
  });

  group('MockProductService.saveProduct', () {
    test('produto novo recebe id e data', () async {
      final service = MockProductService();
      final saved = await service.saveProduct(
        const Product(
          id: '',
          name: 'Casaco',
          category: 'Casacos',
          price: 59.9,
          sizes: ['M'],
        ),
      );
      expect(saved.id, '9');
      expect(saved.createdAt, isNotNull);
      expect((await service.fetchProducts()).length, 9);
    });

    test('fillMissingDates usa as datas dos produtos de exemplo', () async {
      const semData = Product(
        id: '3',
        name: 'Hoodie',
        category: 'Hoodies',
        price: 39.9,
        sizes: ['M'],
      );
      final novo = semData.copyWith(id: '42');
      final service = MockProductService([semData, novo]);

      await fillMissingDates(service, [semData, novo]);
      final all = await service.fetchProducts();
      expect(all[0].createdAt, DateTime(2026, 11, 15)); // como no exemplo "3"
      expect(all[1].createdAt, isNotNull); // sem exemplo: hoje
    });

    test('editar troca o produto', () async {
      final service = MockProductService();
      final first = (await service.fetchProducts()).first;
      await service.saveProduct(first.copyWith(price: 9.99, hidden: true));
      final again = (await service.fetchProducts()).first;
      expect(again.price, 9.99);
      expect(again.hidden, isTrue);
    });
  });

  group('Ecrã "Gerir produtos"', () {
    Future<MockProductService> setUp(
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
      final products = MockProductService();

      await tester.pumpWidget(
        MyApp(auth: auth, orders: orders, products: products),
      );
      await tester.pump();
      await tester.tap(find.text('Perfil'));
      await tester.pumpAndSettle();
      return products;
    }

    testWidgets('cliente normal não vê o botão', (tester) async {
      await setUp(tester, admin: false);
      expect(find.text('Gerir produtos'), findsNothing);
    });

    testWidgets('administrador adiciona um produto e ele aparece na loja', (
      tester,
    ) async {
      final products = await setUp(tester, admin: true);

      await tester.tap(find.text('Gerir produtos'));
      await tester.pumpAndSettle();
      expect(find.text('8 produtos · 8 na loja'), findsOneWidget);

      await tester.tap(find.text('Novo produto'));
      await tester.pumpAndSettle();

      // Gravar vazio mostra os erros e não grava
      await tester.ensureVisible(find.text('Adicionar produto'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Adicionar produto'));
      await tester.pumpAndSettle();
      expect((await products.fetchProducts()).length, 8);
      await tester.ensureVisible(find.text('Nome'));
      await tester.pumpAndSettle();
      expect(find.text('Preenche este campo.'), findsNWidgets(2));

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'Casaco de Lã');
      await tester.enterText(fields.at(1), 'Quente e macio.');
      await tester.enterText(fields.at(2), '59,90');
      await tester.enterText(fields.at(3), 'Casacos');
      await tester.enterText(fields.at(4), 'S, M, L');
      await tester.ensureVisible(find.text('Adicionar produto'));
      await tester.tap(find.text('Adicionar produto'));
      await tester.pumpAndSettle();

      final saved = (await products.fetchProducts()).last;
      expect(saved.name, 'Casaco de Lã');
      expect(saved.description, 'Quente e macio.');
      expect(saved.price, 59.9);
      expect(saved.sizes, ['S', 'M', 'L']);
      expect(find.text('9 produtos · 9 na loja'), findsOneWidget);

      // Aparece na loja
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Início'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Casaco de Lã'),
        300,
        scrollable: find
            .descendant(
              of: find.byType(GridView).first,
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(find.text('Casaco de Lã'), findsOneWidget);
    });

    testWidgets('esconder tira o produto da loja', (tester) async {
      final products = await setUp(tester, admin: true);
      final first = (await products.fetchProducts()).first;

      await tester.tap(find.text('Gerir produtos'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(Switch).first);
      await tester.pumpAndSettle();

      expect((await products.fetchProducts()).first.hidden, isTrue);
      expect(
        find.text('8 produtos · 7 na loja · 1 escondidos'),
        findsOneWidget,
      );

      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Início'));
      await tester.pumpAndSettle();
      expect(find.text(first.name), findsNothing);
    });
  });
}
