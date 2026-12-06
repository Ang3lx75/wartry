import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/order.dart';
import '../models/product.dart';
import '../models/size_profile.dart';
import '../services/auth_service.dart';
import '../services/cart_service.dart';
import '../services/local_storage.dart';
import '../services/order_service.dart';
import '../services/partner_service.dart';
import '../services/payment_service.dart';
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
final productServiceProvider = Provider<ProductService>(
  (ref) => MockProductService(),
);

/// Contas de parceiro: pedidos e aprovação (Firestore ou memória).
final partnerServiceProvider = Provider<PartnerService>(
  (ref) => LocalPartnerService(),
);

/// Contas de parceiro DESLIGADAS por agora (decidido a 04/12/2026): é o
/// administrador quem põe as peças. Para voltar a ligar, muda para `true`:
/// aparece "Comprador / Parceiro" ao criar conta, o aviso de pedido pendente,
/// a "Área do parceiro" e "Aprovar parceiros" no Perfil.
const kPartnersEnabled = false;

/// Se as contas de parceiro estão ligadas (os testes podem forçar `true`).
final partnersEnabledProvider = Provider<bool>((ref) => kPartnersEnabled);

/// Onde se guardam as encomendas (Firestore ou memória).
final orderServiceProvider = Provider<OrderService>(
  (ref) => LocalOrderService(),
);

/// Pagamentos online (Stripe, ou indisponíveis sem Firebase).
final paymentServiceProvider = Provider<PaymentService>(
  (ref) => LocalPaymentService(),
);

/// Onde se guardam favoritos e carrinho sem sessão (telemóvel ou memória).
final localStorageProvider = Provider<LocalStorage>((ref) => MemoryStorage());

/// Cria o armazenamento na nuvem de uma conta (`FirestoreStorage`).
/// `null` = sem nuvem: tudo fica no [localStorageProvider] (testes, sem Firebase).
final cloudStorageFactoryProvider =
    Provider<LocalStorage Function(String uid)?>((ref) => null);

/// Id da conta com sessão iniciada, ou `null`. Muda ao entrar/sair.
final currentUserIdProvider = Provider<String?>((ref) {
  final auth = ref.watch(authServiceProvider);
  void changed() => ref.invalidateSelf();
  auth.addListener(changed);
  ref.onDispose(() => auth.removeListener(changed));
  return auth.currentUser?.id;
});

/// Onde se guardam AGORA favoritos e carrinho: na nuvem da conta com sessão
/// (se houver nuvem) ou no telemóvel.
final storageProvider = Provider<LocalStorage>((ref) {
  final uid = ref.watch(currentUserIdProvider);
  final cloud = ref.watch(cloudStorageFactoryProvider);
  if (uid == null || cloud == null) return ref.watch(localStorageProvider);
  return cloud(uid);
});

// ---------------------------------------------------------------------------
// Dados da loja
// ---------------------------------------------------------------------------

/// Produtos da loja (só se vão buscar uma vez, mesmo que a conta mude).
final productListProvider = FutureProvider<List<Product>>((ref) {
  return ref.watch(productServiceProvider).fetchProducts();
});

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
/// os ecrãs mostram a rodinha. Volta a carregar quando se entra ou sai da conta.
///
/// Ao entrar numa conta com nuvem, o que se juntou sem sessão (no telemóvel)
/// passa para a conta e o telemóvel fica limpo — assim o carrinho de quem
/// carregou em "Entrar para finalizar" não desaparece.
final storeDataProvider = FutureProvider<StoreData>((ref) async {
  final storage = ref.watch(storageProvider);
  final local = ref.watch(localStorageProvider);
  final products = await ref.watch(productListProvider.future);

  if (identical(storage, local)) {
    return StoreData(
      products: products,
      favorites: await local.loadFavorites(),
      cartEntries: await local.loadCart(),
    );
  }

  final localFavorites = await local.loadFavorites();
  final localCart = await local.loadCart();
  Set<String> cloudFavorites;
  List<Map<String, dynamic>> cloudCart;
  try {
    cloudFavorites = await storage.loadFavorites();
    cloudCart = await storage.loadCart();
  } catch (e) {
    // Sem nuvem (ex.: sem rede na primeira vez): mostra o que há no telemóvel
    // e não o apaga. As gravações seguintes não apagam nada na nuvem.
    debugPrint('Não deu para ler a conta no Firestore: $e');
    return StoreData(
      products: products,
      favorites: localFavorites,
      cartEntries: localCart,
    );
  }

  final favorites = {...cloudFavorites, ...localFavorites};
  final cartEntries = mergeCartEntries(cloudCart, localCart);
  if (localFavorites.isNotEmpty || localCart.isNotEmpty) {
    await storage.saveFavorites(favorites);
    await storage.saveCart(cartEntries);
    await local.saveFavorites({});
    await local.saveCart([]);
  }
  return StoreData(
    products: products,
    favorites: favorites,
    cartEntries: cartEntries,
  );
});

/// Junta dois carrinhos: a mesma peça (produto + tamanho) soma as quantidades.
List<Map<String, dynamic>> mergeCartEntries(
  List<Map<String, dynamic>> a,
  List<Map<String, dynamic>> b,
) {
  final merged = <String, Map<String, dynamic>>{};
  for (final entry in [...a, ...b]) {
    final key = '${entry['productId']}_${entry['size']}';
    final existing = merged[key];
    final quantity = entry['quantity'];
    if (existing == null) {
      merged[key] = {...entry};
    } else if (existing['quantity'] is int && quantity is int) {
      existing['quantity'] = (existing['quantity'] as int) + quantity;
    }
  }
  return merged.values.toList();
}

/// `true` quando os dados da conta atual já chegaram (e não estão a recarregar).
/// Antes disso não se grava nada, para não pôr dados de uma conta noutra.
bool _storeReady(Ref ref) {
  final data = ref.read(storeDataProvider);
  return data.hasValue && !data.isLoading;
}

/// Lista de produtos da loja, sem os escondidos (vazia enquanto carrega).
/// O carrinho usa `storeDataProvider` direto, para não perder peças escondidas.
final productsProvider = Provider<List<Product>>((ref) {
  final all = ref.watch(storeDataProvider).value?.products ?? const [];
  return all.where((p) => !p.hidden).toList();
});

/// Todos os produtos, incluindo os escondidos ("Gerir produtos").
final adminProductsProvider = FutureProvider.autoDispose<List<Product>>((ref) {
  return ref.watch(productServiceProvider).fetchProducts();
});

// ---------------------------------------------------------------------------
// Favoritos
// ---------------------------------------------------------------------------

/// Ids dos produtos com coração. Cada mudança fica gravada.
class FavoritesNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() {
    final data = ref.watch(storeDataProvider);
    // A recarregar (mudou a conta): vazio até chegarem os da conta nova.
    return data.isLoading ? <String>{} : {...?data.value?.favorites};
  }

  void toggle(String productId) {
    state = state.contains(productId)
        ? ({...state}..remove(productId))
        : {...state, productId};
    save();
  }

  /// Grava os favoritos (só depois de carregar, para não apagar o que há).
  void save() {
    if (!_storeReady(ref)) return;
    ref.read(storageProvider).saveFavorites(state);
  }
}

final favoritesProvider = NotifierProvider<FavoritesNotifier, Set<String>>(
  FavoritesNotifier.new,
);

// ---------------------------------------------------------------------------
// Carrinho
// ---------------------------------------------------------------------------

/// O carrinho, partilhado por todos os ecrãs. É restaurado quando os dados
/// chegam e, daí para a frente, gravado a cada mudança.
final cartProvider = Provider<CartService>((ref) {
  final storage = ref.watch(storageProvider);
  final cart = CartService();
  var loaded = false;

  void save() {
    if (loaded) storage.saveCart(cart.toEntries());
  }

  ref.listen<AsyncValue<StoreData>>(storeDataProvider, (_, next) {
    final data = next.value;
    if (data == null || loaded || next.isLoading) return;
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
// Encomendas
// ---------------------------------------------------------------------------

/// Encomendas da conta com sessão (vazio sem sessão). Volta a carregar ao
/// mudar de conta ou com `ref.invalidate(ordersProvider)` depois de encomendar.
final ordersProvider = FutureProvider<List<Order>>((ref) {
  final uid = ref.watch(currentUserIdProvider);
  if (uid == null) return Future.value(const <Order>[]);
  return ref.watch(orderServiceProvider).fetchOrders(uid);
});

// ---------------------------------------------------------------------------
// Recomendador de tamanhos
// ---------------------------------------------------------------------------

/// Medidas do cliente. Com sessão vêm da conta e gravam-se lá; sem sessão
/// ficam só enquanto a app está aberta (não se guardam no aparelho).
class SizeProfileNotifier extends AsyncNotifier<SizeProfile?> {
  @override
  Future<SizeProfile?> build() async {
    final uid = ref.watch(currentUserIdProvider);
    if (uid == null) return null;
    final data = await ref.watch(storageProvider).loadSizeProfile();
    return data == null ? null : SizeProfile.fromMap(data);
  }

  Future<void> save(SizeProfile profile) async {
    state = AsyncData(profile);
    if (ref.read(currentUserIdProvider) == null) return;
    await ref.read(storageProvider).saveSizeProfile(profile.toMap());
  }
}

final sizeProfileProvider =
    AsyncNotifierProvider<SizeProfileNotifier, SizeProfile?>(
      SizeProfileNotifier.new,
    );

/// Se a conta com sessão é de administrador (falso sem sessão).
final isAdminProvider = FutureProvider<bool>((ref) {
  final uid = ref.watch(currentUserIdProvider);
  if (uid == null) return Future.value(false);
  return ref.watch(orderServiceProvider).isAdmin(uid);
});

// ---------------------------------------------------------------------------
// Parceiros
// ---------------------------------------------------------------------------

/// Estado de parceiro da conta com sessão (comprador sem sessão).
/// Recarrega com `ref.invalidate(partnerStatusProvider)`.
final partnerStatusProvider = FutureProvider<PartnerStatus>((ref) {
  final uid = ref.watch(currentUserIdProvider);
  if (uid == null || !ref.watch(partnersEnabledProvider)) {
    return Future.value(PartnerStatus.none);
  }
  return ref.watch(partnerServiceProvider).status(uid);
});

/// Se a conta com sessão é de parceiro aprovado.
final isPartnerProvider = Provider<bool>(
  (ref) => ref.watch(partnerStatusProvider).value == PartnerStatus.approved,
);

/// Pedidos de parceiro pendentes (ecrã "Aprovar parceiros", só administradores).
final partnerRequestsProvider = FutureProvider<List<PartnerRequest>>((ref) {
  ref.watch(currentUserIdProvider); // volta a carregar ao mudar de conta
  return ref.watch(partnerServiceProvider).fetchRequests();
});

/// Todas as encomendas da loja (ecrã "Gerir encomendas", só administradores).
final allOrdersProvider = FutureProvider<List<Order>>((ref) {
  ref.watch(currentUserIdProvider); // volta a carregar ao mudar de conta
  return ref.watch(orderServiceProvider).fetchAllOrders();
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

final homeTabProvider = NotifierProvider<HomeTabNotifier, int>(
  HomeTabNotifier.new,
);

/// Grava favoritos e carrinho (ao sair da app).
void saveAll(WidgetRef ref) {
  final data = ref.read(storeDataProvider);
  if (!data.hasValue || data.isLoading) return;
  ref.read(favoritesProvider.notifier).save();
  ref.read(storageProvider).saveCart(ref.read(cartProvider).toEntries());
}
