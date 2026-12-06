import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:wartry/main.dart';
import 'package:wartry/models/product.dart';
import 'package:wartry/models/size_profile.dart';
import 'package:wartry/services/auth_service.dart';
import 'package:wartry/services/local_storage.dart';
import 'package:wartry/services/mock_products.dart';
import 'package:wartry/services/size_recommender.dart';

Product _byName(String name) => mockProducts.firstWhere((p) => p.name == name);

void main() {
  final tshirt = _byName('T-shirt Oversize Preta'); // S, M, L, XL
  final hoodie = _byName('Hoodie com Capuz Cinza'); // M, L, XL
  final calcas = _byName('Calças Cargo Verde'); // 38, 40, 42, 44
  final sapatilhas = _byName('Sapatilhas Brancas'); // 39 a 43
  final bone = _byName('Boné Preto Ajustável'); // Único

  group('Tipo de tamanhos', () {
    test('letras, calças, sapatos e único', () {
      expect(sizeKindOf(tshirt), SizeKind.letters);
      expect(sizeKindOf(calcas), SizeKind.trousers);
      expect(sizeKindOf(sapatilhas), SizeKind.shoes);
      expect(sizeKindOf(bone), SizeKind.none);
    });
  });

  group('Recomendação', () {
    test('altura e peso → M', () {
      final rec = recommendSize(
        tshirt,
        const SizeProfile(height: 175, weight: 70),
      )!;
      expect(rec.size, 'M');
      expect(rec.basis, 'pela altura e peso');
      expect(rec.note, isNull);
    });

    test('o peito manda mais do que o peso', () {
      final rec = recommendSize(
        tshirt,
        const SizeProfile(height: 175, weight: 70, chest: 105),
      )!;
      expect(rec.size, 'L');
      expect(rec.basis, 'pelo peito (105 cm)');
    });

    test('muito alto sobe um tamanho', () {
      expect(
        recommendSize(tshirt, const SizeProfile(height: 192, weight: 70))!.size,
        'L',
      );
    });

    test('tamanho que a peça não tem: o mais perto e um aviso', () {
      // 55 kg → S, mas o hoodie começa no M
      final rec = recommendSize(hoodie, const SizeProfile(weight: 55))!;
      expect(rec.size, 'M');
      expect(rec.note, contains('seria S'));
    });

    test('calças pela cintura e pelo peso', () {
      expect(recommendSize(calcas, const SizeProfile(waist: 82))!.size, '40');
      expect(recommendSize(calcas, const SizeProfile(waist: 77))!.size, '38');
      expect(
        recommendSize(calcas, const SizeProfile(height: 175, weight: 70))!.size,
        '40',
      );
    });

    test('sapatos pelo pé', () {
      final rec = recommendSize(sapatilhas, const SizeProfile(foot: 26))!;
      expect(rec.size, '41');
      expect(rec.basis, 'pelo pé (26 cm)');
      // Pé grande: 46 não existe, fica o 43 com aviso
      final big = recommendSize(sapatilhas, const SizeProfile(foot: 29))!;
      expect(big.size, '43');
      expect(big.note, isNotNull);
    });

    test('faltam medidas ou peça de tamanho único', () {
      const soAltura = SizeProfile(height: 175);
      expect(recommendSize(tshirt, soAltura), isNull);
      expect(missingMeasureFor(tshirt, soAltura), 'o peso (ou o peito)');
      expect(missingMeasureFor(sapatilhas, soAltura), 'o comprimento do pé');
      expect(recommendSize(bone, const SizeProfile(weight: 70)), isNull);
      expect(missingMeasureFor(bone, soAltura), isNull);
    });

    test('SizeProfile vai e volta do mapa', () {
      const p = SizeProfile(height: 180, weight: 75.5, foot: 27);
      final copia = SizeProfile.fromMap(p.toMap());
      expect(copia.height, 180);
      expect(copia.weight, 75.5);
      expect(copia.chest, isNull);
      expect(copia.foot, 27);
    });
  });

  group('Ecrã do produto', () {
    Future<void> openHoodie(
      WidgetTester tester, {
      AuthService? auth,
      LocalStorage? storage,
    }) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MyApp(auth: auth, storage: storage));
      await tester.pump();
      await tester.tap(find.text('Hoodie com Capuz Cinza'));
      await tester.pumpAndSettle();
    }

    Future<void> fillAndSubmit(WidgetTester tester) async {
      await tester.tap(find.text('Qual é o meu tamanho?'));
      await tester.pumpAndSettle();
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), '175');
      await tester.enterText(fields.at(1), '70');
      await tester.tap(find.text('Ver o meu tamanho'));
      await tester.pumpAndSettle();
    }

    testWidgets('boné (tamanho único) não tem recomendador', (tester) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const MyApp());
      await tester.pump();
      await tester.scrollUntilVisible(
        find.text('Boné Preto Ajustável'),
        300,
        scrollable: find
            .descendant(
              of: find.byType(GridView).first,
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.tap(find.text('Boné Preto Ajustável'));
      await tester.pumpAndSettle();
      expect(find.text('Qual é o meu tamanho?'), findsNothing);
    });

    testWidgets('sem sessão: recomenda e escolhe o tamanho', (tester) async {
      await openHoodie(tester);
      await fillAndSubmit(tester);
      expect(
        find.text('Recomendado para ti: M (pela altura e peso)'),
        findsOneWidget,
      );
      // Já ficou escolhido: não aparece "Escolher M"
      expect(find.text('Escolher M'), findsNothing);
    });

    testWidgets('com sessão: as medidas ficam na conta', (tester) async {
      final auth = LocalAuthService();
      await auth.signUp(
        name: 'Rita',
        email: 'rita@exemplo.pt',
        password: 'segredo123',
      );
      final storage = MemoryStorage();
      await openHoodie(tester, auth: auth, storage: storage);
      expect(
        find.text('As medidas ficam guardadas na tua conta.'),
        findsNothing,
      );

      await fillAndSubmit(tester);
      final saved = await storage.loadSizeProfile();
      expect(saved, {'height': 175.0, 'weight': 70.0});
    });
  });
}
