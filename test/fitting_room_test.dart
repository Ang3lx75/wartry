import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:wartry/main.dart';
import 'package:wartry/models/product.dart';
import 'package:wartry/models/size_profile.dart';
import 'package:wartry/services/mock_products.dart';
import 'package:wartry/services/size_recommender.dart';
import 'package:wartry/widgets/fitting_room.dart';

Product _byName(String name) => mockProducts.firstWhere((p) => p.name == name);

void main() {
  final tshirt = _byName('T-shirt Oversize Preta'); // S, M, L, XL
  final calcas = _byName('Calças Cargo Verde'); // 38, 40, 42, 44
  final sapatilhas = _byName('Sapatilhas Brancas');
  final bone = _byName('Boné Preto Ajustável');
  const medio = SizeProfile(height: 175, weight: 70);

  group('Provador (regras)', () {
    test('só peças de vestir têm provador', () {
      expect(hasFittingRoom(tshirt), isTrue);
      expect(hasFittingRoom(calcas), isTrue);
      expect(hasFittingRoom(sapatilhas), isFalse);
      expect(hasFittingRoom(bone), isFalse);
      expect(tryOn(sapatilhas, '41', const SizeProfile(foot: 26)), isNull);
    });

    test('t-shirt: o tamanho recomendado fica bem, os outros não', () {
      expect(recommendSize(tshirt, medio)!.size, 'M');
      final m = tryOn(tshirt, 'M', medio)!;
      expect(m.width, FitWidth.good);
      expect(m.length, FitLength.good);
      expect(m.summary, 'Fica bem · comprimento certo');
      expect(tryOn(tshirt, 'S', medio)!.width, FitWidth.tight);
      expect(tryOn(tshirt, 'XL', medio)!.width, FitWidth.loose);
    });

    test('comprimento: alto fica curta, baixo fica comprida', () {
      const alto = SizeProfile(height: 195, weight: 70);
      const baixo = SizeProfile(height: 155, weight: 70);
      expect(tryOn(tshirt, 'M', alto)!.length, FitLength.short);
      expect(tryOn(tshirt, 'M', baixo)!.length, FitLength.long);
    });

    test('calças: cintura e plural', () {
      expect(recommendSize(calcas, medio)!.size, '40');
      expect(tryOn(calcas, '40', medio)!.width, FitWidth.good);
      expect(tryOn(calcas, '38', medio)!.width, FitWidth.tight);
      final largas = tryOn(calcas, '44', medio)!;
      expect(largas.width, FitWidth.loose);
      expect(largas.summary, startsWith('Largas'));
    });

    test('peito medido manda mais do que o peso', () {
      const peitoGrande = SizeProfile(height: 175, weight: 70, chest: 112);
      expect(tryOn(tshirt, 'M', peitoGrande)!.width, FitWidth.tight);
    });

    test('sem medidas não há provador', () {
      expect(tryOn(tshirt, 'M', const SizeProfile(height: 175)), isNull);
    });
  });

  group('Provador (ecrã)', () {
    testWidgets('pede medidas, veste a peça e troca de tamanho', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const MyApp());
      await tester.pump();
      await tester.tap(find.text('T-shirt Oversize Preta'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Experimentar no provador'));
      await tester.pumpAndSettle();
      expect(find.text('Provador'), findsOneWidget);

      // Ainda sem medidas
      await tester.tap(find.text('Pôr as minhas medidas'));
      await tester.pumpAndSettle();
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), '175');
      await tester.enterText(fields.at(1), '70');
      await tester.tap(find.text('Ver o meu tamanho'));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('fitting-room-figure')), findsOneWidget);
      expect(
        find.text('Tamanho M: Fica bem · comprimento certo'),
        findsOneWidget,
      );

      // Roda o manequim com o dedo
      expect(
        find.text('Arrasta para rodar em todas as direções'),
        findsOneWidget,
      );
      await tester.drag(
        find.byKey(const ValueKey('fitting-room-figure')),
        const Offset(-150, 0),
      );
      await tester.pump();
      await tester.drag(
        find.byKey(const ValueKey('fitting-room-figure')),
        const Offset(0, -300), // ver de baixo
      );
      await tester.pump();

      await tester.tap(find.widgetWithText(ChoiceChip, 'XL'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Tamanho XL: Larga'), findsOneWidget);

      // "Escolher XL" volta ao detalhe com o XL escolhido
      await tester.tap(find.text('Escolher XL'));
      await tester.pumpAndSettle();
      expect(find.text('Provador'), findsNothing);
      await tester.scrollUntilVisible(
        find.text('XL'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      final chip = tester.widget<ChoiceChip>(
        find.ancestor(of: find.text('XL'), matching: find.byType(ChoiceChip)),
      );
      expect(chip.selected, isTrue);
    });
  });
}
