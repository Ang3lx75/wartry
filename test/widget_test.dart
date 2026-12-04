import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:wartry/main.dart';
import 'package:wartry/services/local_storage.dart';

/// Abre a app num ecrã do tamanho de um telemóvel (360 x 780).
Future<void> pumpApp(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const MyApp());
  await tester.pump(); // deixa os produtos carregarem
}

void main() {
  testWidgets('Ecrã Início mostra o título e os produtos', (tester) async {
    await pumpApp(tester);

    expect(find.text('Wartry'), findsOneWidget);
    expect(find.text('Pesquisar'), findsOneWidget);
    expect(find.text('T-shirt Oversize Preta'), findsOneWidget);
    expect(find.text('19,90 €'), findsOneWidget);
  });

  testWidgets('Categoria filtra os produtos', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Hoodies'));
    await tester.pump();

    expect(find.text('Hoodie com Capuz Cinza'), findsOneWidget);
    expect(find.text('T-shirt Oversize Preta'), findsNothing);
  });

  testWidgets('Ordenar por preço põe o mais barato primeiro', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.byKey(const Key('sortButton')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Preço: mais baixo'));
    await tester.pumpAndSettle();

    // O boné (12,90 €) é o mais barato e passa a ser o primeiro da grelha.
    final bone = tester.getTopLeft(find.text('Boné Preto Ajustável'));
    final tshirt = tester.getTopLeft(find.text('T-shirt Oversize Preta'));
    expect(bone.dy, lessThan(tshirt.dy));
  });

  testWidgets('Pesquisa sem resultados mostra mensagem', (tester) async {
    await pumpApp(tester);

    await tester.enterText(find.byType(TextField), 'xyz');
    await tester.pump();

    expect(find.text('Não encontrámos nenhum produto.'), findsOneWidget);
  });

  testWidgets('Tocar no produto abre o detalhe com tamanhos', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('T-shirt Oversize Preta'));
    await tester.pumpAndSettle();

    expect(find.text('Tamanho'), findsOneWidget);
    expect(find.text('Adicionar ao carrinho'), findsOneWidget);
    for (final size in ['S', 'M', 'L', 'XL']) {
      expect(find.widgetWithText(ChoiceChip, size), findsOneWidget);
    }
  });

  testWidgets('Detalhe pede tamanho antes de adicionar', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('T-shirt Oversize Preta'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Adicionar ao carrinho'));
    await tester.pump();
    expect(find.text('Escolhe um tamanho primeiro.'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'M'));
    await tester.tap(find.text('Adicionar ao carrinho'));
    await tester.pump();
    expect(
      find.text('T-shirt Oversize Preta (M) adicionado ao carrinho.'),
      findsOneWidget,
    );
  });

  testWidgets('Favorito no detalhe aparece no ecrã Início', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('T-shirt Oversize Preta'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Adicionar aos favoritos'));
    await tester.pump();

    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.favorite), findsOneWidget);
  });

  testWidgets('Favoritos vazio mostra mensagem e volta ao Início', (
    tester,
  ) async {
    await pumpApp(tester);

    await tester.tap(find.text('Favoritos'));
    await tester.pump();
    expect(find.text('Ainda não tens favoritos.'), findsOneWidget);

    await tester.tap(find.text('Ver produtos'));
    await tester.pump();
    expect(find.text('Pesquisar'), findsOneWidget);
  });

  testWidgets('Favoritos mostra e remove produtos', (tester) async {
    await pumpApp(tester);

    // Marca o primeiro produto (T-shirt Oversize Preta)
    await tester.tap(find.byIcon(Icons.favorite_border).first);
    await tester.pump();

    await tester.tap(find.text('Favoritos'));
    await tester.pump();
    expect(find.text('1 favorito'), findsOneWidget);
    expect(find.text('T-shirt Oversize Preta'), findsOneWidget);
    expect(find.text('T-shirt Básica Branca'), findsNothing);

    // Tirar o coração remove-o da lista
    await tester.tap(
      find.descendant(
        of: find.byType(GridView),
        matching: find.byIcon(Icons.favorite),
      ),
    );
    await tester.pump();
    expect(find.text('Ainda não tens favoritos.'), findsOneWidget);
  });

  testWidgets('Coração marca o produto como favorito', (tester) async {
    await pumpApp(tester);

    expect(find.byIcon(Icons.favorite), findsNothing);

    await tester.tap(find.byIcon(Icons.favorite_border).first);
    await tester.pump();

    expect(find.byIcon(Icons.favorite), findsOneWidget);
  });

  testWidgets('Ao sair da app volta a gravar os favoritos', (tester) async {
    final storage = MemoryStorage();
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MyApp(storage: storage));
    await tester.pump();

    await tester.tap(find.byIcon(Icons.favorite_border).first);
    await tester.pump();

    // Apaga o que foi gravado no toque, para provar que a saída grava de novo.
    await storage.saveFavorites(<String>{});
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();

    expect(await storage.loadFavorites(), isNotEmpty);
  });
}
