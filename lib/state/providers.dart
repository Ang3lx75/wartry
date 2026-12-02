import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/product.dart';
import '../services/auth_service.dart';
import '../services/cart_service.dart';
import '../services/local_storage.dart';
import '../services/product_service.dart';

// ---------------------------------------------------------------------------
// Serviços. Os valores por omissão são as versões locais (as dos testes);
// o `MyApp` troca-os pelos verdadeiros com `overrides` no ProviderScope.
// ---------------------------------------------------------------------------

/// Sistema de contas (Firebase ou local).
final authServiceProvider = Provider<AuthService>((ref) {
  final auth = LocalAuthService();
  ref.onDispose(auth.dispose);
  return auth;
});

/// De onde vêm os produtos (Firestore ou lista falsa).
final productServiceProvider =
    Provider<ProductService>((ref) => MockProductService());

/// Onde se guardam favoritos e carrinho (telemóvel ou memória).
final localStorageProvider = Provider<LocalStorage>((ref) => MemoryStorage());

// ---------------------------------------------------------------------------
// Dados da loja
// ---------------------------------------------------------------------------

/// Tudo o que a app precisa ao abrir, carregado de uma vez.
class StoreData {
  final List<Product> products;
  final Set<String> favorites;
  final List<Map<String, dynamic>> cartEntries;

  const StoreData({
    required this.products,
    required this.favorites,
    required this.cartEntries,
  });
}

/// Carrega produtos, favoritos e carrinho gravado. Enquanto carrega,
/// os ecrãs mostram a rodinha.
final storeDataProvider = FutureProvider<StoreData>((ref) async {
  final storage = ref.watch(localStorageProvider);
  final products = await ref.watch(productServiceProvider).fetchProducts();
  final favorites = await storage.loadFavorites();
  final cartEntries = await storage.loadCart();
  return StoreData(
    products: products,
    favorites: favorites,
    cartEntries: cartEntries,
  );
});

/// Lista de produtos da loja (vazia enquanto carrega).
final productsProvider = Provider<List<Product>>((ref) {
  return ref.watch(storeDataProvider).value?.products ?? const [];
});

// ---------------------------------------------------------------------------
// Favoritos
// ---------------------------------------------------------------------------

/// Ids dos produtos com coração. Cada mudança fica gravada.
class FavoritesNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() {
    return {...?ref.watch(storeDataProvider).value?.favorites};
  }

  bool _loaded() => ref.read(storeDataProvider).hasValue;

  void toggle(String productId) {
    state = state.contains(productId)
        ? ({...state}..remove(productId))
        : {...state, productId};
    save();
  }

  /// Grava os favoritos (só depois de carregar, para não apagar o que há).
  void save() {
    if (!_loaded()) return;
    ref.read(localStorageProvider).saveFavorites(state);
  }
}

final favoritesProvider =
    NotifierProvider<FavoritesNotifier, Set<String>>(FavoritesNotifier.new);

// ---------------------------------------------------------------------------
// Carrinho
// ---------------------------------------------------------------------------

/// O carrinho, partilhado por todos os ecrãs. É restaurado quando os dados
/// chegam e, daí para a frente, gravado a cada mudança.
final cartProvider = Provider<CartService>((ref) {
  final storage = ref.watch(localStorageProvider);
  final cart = CartService();
  var loaded = false;

  void save() {
    if (loaded) storage.saveCart(cart.toEntries());
  }

  ref.listen<AsyncValue<StoreData>>(storeDataProvider, (_, next) {
    final data = next.value;
    if (data == null || loaded) return;
    cart.restore(data.products, data.cartEntries);
    loaded = true;
  }, fireImmediately: true);

  cart.addListener(save);
  ref.onDispose(() {
    cart.removeListener(save);
    cart.dispose();
  });
  return cart;
});

// ---------------------------------------------------------------------------
// Navegação
// ---------------------------------------------------------------------------

/// Separadores da barra de baixo.
abstract final class HomeTab {
  static const int inicio = 0;
  static const int favoritos = 1;
  static const int carrinho = 2;
  static const int perfil = 3;
}

/// Separador aberto no ecrã Início (outros ecrãs podem mudá-lo,
/// ex.: "Ver carrinho" no detalhe do produto).
class HomeTabNotifier extends Notifier<int> {
  @override
  int build() => HomeTab.inicio;

  void select(int index) => state = index;
}

final homeTabProvider =
    NotifierProvider<HomeTabNotifier, int>(HomeTabNotifier.new);

/// Grava favoritos e carrinho (ao sair da app).
void saveAll(WidgetRef ref) {
  if (!ref.read(storeDataProvider).hasValue) return;
  ref.read(favoritesProvider.notifier).save();
  ref.read(localStorageProvider).saveCart(ref.read(cartProvider).toEntries());
}
