import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:wartry/main.dart';
import 'package:wartry/services/auth_service.dart';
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
      expect(await storage.loadFavorites(), {
        mockProducts[0].id,
        mockProducts[1].id,
      });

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

    test('juntar carrinhos soma a mesma peça e mantém as outras', () {
      final merged = mergeCartEntries(
        [
          {'productId': 'a', 'size': 'M', 'quantity': 1},
        ],
        [
          {'productId': 'a', 'size': 'M', 'quantity': 2},
          {'productId': 'a', 'size': 'L', 'quantity': 1},
        ],
      );
      expect(merged, [
        {'productId': 'a', 'size': 'M', 'quantity': 3},
        {'productId': 'a', 'size': 'L', 'quantity': 1},
      ]);
    });

    test('ao entrar, o que havia sem sessão passa para a nuvem da conta; '
        'ao sair, fica vazio; ao voltar, regressa', () async {
      final local = MemoryStorage();
      final clouds = <String, MemoryStorage>{};
      final auth = LocalAuthService();
      final container = ProviderContainer(
        overrides: [
          authServiceProvider.overrideWithValue(auth),
          localStorageProvider.overrideWithValue(local),
          cloudStorageFactoryProvider.overrideWithValue(
            (uid) => clouds.putIfAbsent(uid, MemoryStorage.new),
          ),
        ],
      );
      addTearDown(container.dispose);
      container.listen(cartProvider, (_, _) {});
      container.listen(favoritesProvider, (_, _) {});
      await container.read(storeDataProvider.future);

      // Sem sessão: favorito e peça no carrinho ficam no telemóvel.
      container.read(favoritesProvider.notifier).toggle(mockProducts[0].id);
      container.read(cartProvider).add(mockProducts[1], 'M');
      expect(await local.loadFavorites(), {mockProducts[0].id});

      // Entra: tudo passa para a conta e o telemóvel fica limpo.
      await auth.signUp(name: 'Ana', email: 'ana@x.pt', password: 'segredo1');
      await container.read(storeDataProvider.future);
      final cloud = clouds['ana@x.pt']!;
      expect(await cloud.loadFavorites(), {mockProducts[0].id});
      expect((await cloud.loadCart()).single['productId'], mockProducts[1].id);
      expect(await local.loadFavorites(), isEmpty);
      expect(await local.loadCart(), isEmpty);
      expect(container.read(favoritesProvider), {mockProducts[0].id});
      expect(container.read(cartProvider).totalItems, 1);

      // Com sessão, as mudanças vão para a nuvem.
      container.read(cartProvider).add(mockProducts[2], 'L');
      expect((await cloud.loadCart()).length, 2);
      expect(await local.loadCart(), isEmpty);

      // Sai: carrinho e favoritos vazios (os da conta ficam na nuvem).
      await auth.signOut();
      await container.read(storeDataProvider.future);
      expect(container.read(favoritesProvider), isEmpty);
      expect(container.read(cartProvider).totalItems, 0);

      // Volta a entrar: regressa tudo.
      await auth.signIn(email: 'ana@x.pt', password: 'segredo1');
      await container.read(storeDataProvider.future);
      expect(container.read(favoritesProvider), {mockProducts[0].id});
      expect(container.read(cartProvider).totalItems, 2);
    });

    test('separador começa no Início e pode mudar', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(container.read(homeTabProvider), HomeTab.inicio);
      container.read(homeTabProvider.notifier).select(HomeTab.carrinho);
      expect(container.read(homeTabProvider), HomeTab.carrinho);
    });
  });

  testWidgets('Favorito marcado no detalhe aparece no separador Favoritos', (
    tester,
  ) async {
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
