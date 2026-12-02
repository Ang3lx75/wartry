import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:wartry/main.dart';
import 'package:wartry/services/local_storage.dart';
import 'package:wartry/services/mock_products.dart';
import 'package:wartry/state/providers.dart';

/// Cria um "contentor" de providers com o armazenamento dado
/// e espera que os dados da loja carreguem.
Future<ProviderContainer> loadedContainer(LocalStorage storage) async {
  final container = ProviderContainer(
    overrides: [localStorageProvider.overrideWithValue(storage)],
  );
  addTearDown(container.dispose);
  container.read(cartProvider); // liga o carrinho antes de os dados chegarem
  await container.read(storeDataProvider.future);
  return container;
}

void main() {
  group('Providers', () {
    test('favoritos vêm do armazenamento e cada toque fica gravado', () async {
      final storage = MemoryStorage();
      await storage.saveFavorites({mockProducts[0].id});
      final container = await loadedContainer(storage);

      expect(container.read(favoritesProvider), {mockProducts[0].id});

      container.read(favoritesProvider.notifier).toggle(mockProducts[1].id);
      expect(await storage.loadFavorites(),
          {mockProducts[0].id, mockProducts[1].id});

      container.read(favoritesProvider.notifier).toggle(mockProducts[0].id);
      expect(await storage.loadFavorites(), {mockProducts[1].id});
    });

    test('carrinho é restaurado e cada mudança fica gravada', () async {
      final storage = MemoryStorage();
      await storage.saveCart([
        {'productId': mockProducts[0].id, 'size': 'M', 'quantity': 2},
      ]);
      final container = await loadedContainer(storage);

      final cart = container.read(cartProvider);
      expect(cart.totalItems, 2);

      cart.add(mockProducts[1], 'L');
      expect((await storage.loadCart()).length, 2);
    });

    test('separador começa no Início e pode mudar', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(container.read(homeTabProvider), HomeTab.inicio);
      container.read(homeTabProvider.notifier).select(HomeTab.carrinho);
      expect(container.read(homeTabProvider), HomeTab.carrinho);
    });
  });

  testWidgets('Favorito marcado no detalhe aparece no separador Favoritos',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MyApp());
    await tester.pump();

    // Abre o detalhe do primeiro produto e marca-o como favorito.
    await tester.tap(find.text(mockProducts[0].name));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Adicionar aos favoritos'));
    await tester.pump();
    expect(find.byTooltip('Remover dos favoritos'), findsOneWidget);

    // Volta atrás e vai aos Favoritos.
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Favoritos'));
    await tester.pump();

    expect(find.text('1 favorito'), findsOneWidget);
    expect(find.text(mockProducts[0].name), findsOneWidget);
  });
}
