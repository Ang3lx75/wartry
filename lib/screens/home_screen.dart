import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../models/product.dart';
import '../state/providers.dart';
import '../theme/app_colors.dart';
import '../widgets/animations.dart';
import '../widgets/product_card.dart';
import '../services/auth_service.dart';
import '../services/cart_service.dart';
import '../services/partner_service.dart';
import 'admin_orders_screen.dart';
import 'admin_products_screen.dart';
import 'auth_screens.dart';
import 'cart_view.dart';
import 'partner_requests_screen.dart';
import 'partner_screen.dart';
import 'checkout_screen.dart';
import 'orders_screen.dart';
import 'product_detail_screen.dart';

/// Ecrã principal com os 4 separadores. O estado partilhado (produtos,
/// favoritos, carrinho, separador aberto) vem dos providers em
/// `state/providers.dart`; aqui só fica a pesquisa e a categoria.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with WidgetsBindingObserver {
  static const List<String> _categories = [
    'Todos',
    'T-shirts',
    'Hoodies',
    'Calças',
    'Sapatos',
    'Acessórios',
  ];

  // Estilo de texto claro, para os textos soltos sobre o fundo ameixa
  static const TextStyle _textoClaro = TextStyle(color: AppColors.bege);

  String _selectedCategory = 'Todos';
  String _searchQuery = '';
  ProductSort _sort = ProductSort.recomendados;

  AuthService get _auth => ref.read(authServiceProvider);
  CartService get _cart => ref.read(cartProvider);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _rememberEmail();
  }

  // Ao sair da app (ir para segundo plano ou fechar), grava tudo outra vez.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      saveAll(ref); // só grava depois de carregar
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _goTo(int tab) => ref.read(homeTabProvider.notifier).select(tab);

  void _openCart() => _goTo(HomeTab.carrinho);

  /// Ícone do saco com o número de peças por cima (se houver alguma).
  Widget _bagIcon(
    IconData icon, {
    required Color badgeColor,
    required Color textColor,
  }) {
    return ListenableBuilder(
      listenable: _cart,
      builder: (context, _) {
        final count = _cart.totalItems;
        // O saco dá um salto sempre que o número muda
        return PopOnChange(
          value: count,
          maxScale: 1.25,
          child: Badge(
            isLabelVisible: count > 0,
            label: Text('$count'),
            backgroundColor: badgeColor,
            textColor: textColor,
            child: Icon(icon),
          ),
        );
      },
    );
  }

  /// Abre "Entrar" já com o email da última conta que entrou neste aparelho.
  Future<void> _openLogin() async {
    final lastEmail = await ref.read(localStorageProvider).loadLastEmail();
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => LoginScreen(auth: _auth, initialEmail: lastEmail ?? ''),
      ),
    );
  }

  /// Guarda o email de quem entra, para o próximo "Entrar" já o ter escrito.
  void _rememberEmail() {
    ref.listenManual<String?>(currentUserIdProvider, (previous, uid) {
      final email = _auth.currentUser?.email ?? '';
      if (uid != null && email.isNotEmpty) {
        ref.read(localStorageProvider).saveLastEmail(email);
      }
    }, fireImmediately: true);
  }

  void _openSignUp() =>
      Navigator.of(context)
          .push(MaterialPageRoute(builder: (_) => SignUpScreen(auth: _auth)));

  /// Produtos depois de aplicar a categoria, a pesquisa e a ordenação.
  List<Product> _filter(List<Product> all) {
    final filtered = all.where((product) {
      final matchesCategory =
          _selectedCategory == 'Todos' || product.category == _selectedCategory;
      final matchesSearch = product.name.toLowerCase().contains(
        _searchQuery.toLowerCase(),
      );
      return matchesCategory && matchesSearch;
    }).toList();
    return sortProducts(filtered, _sort);
  }

  /// Botão ao lado da pesquisa que abre a lista de ordenações.
  Widget _buildSortButton() {
    return PopupMenuButton<ProductSort>(
      key: const Key('sortButton'),
      tooltip: 'Ordenar',
      initialValue: _sort,
      color: AppColors.bege,
      onSelected: (sort) => setState(() => _sort = sort),
      itemBuilder: (context) => [
        for (final sort in ProductSort.values)
          PopupMenuItem(
            value: sort,
            child: Row(
              children: [
                SizedBox(
                  width: 18,
                  child: sort == _sort
                      ? const Icon(
                          Icons.check,
                          size: 18,
                          color: AppColors.oliva,
                        )
                      : null,
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    sort.label,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: AppColors.ameixa),
                  ),
                ),
              ],
            ),
          ),
      ],
      child: Container(
        height: 48,
        width: 48,
        decoration: BoxDecoration(
          color: _sort == ProductSort.recomendados
              ? AppColors.bege
              : AppColors.oliva,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(
          Icons.sort,
          color: _sort == ProductSort.recomendados
              ? AppColors.ameixa
              : AppColors.bege,
        ),
      ),
    );
  }

  void _toggleFavorite(String productId) =>
      ref.read(favoritesProvider.notifier).toggle(productId);

  void _openDetail(Product product) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => ProductDetailScreen(product: product),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentIndex = ref.watch(homeTabProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Wartry',
          style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1),
        ),
        centerTitle: false,
        actions: [
          IconButton(
            icon: _bagIcon(
              Icons.shopping_bag_outlined,
              badgeColor: AppColors.bege,
              textColor: AppColors.ameixa,
            ),
            tooltip: 'Carrinho',
            onPressed: _openCart,
          ),
        ],
      ),
      // Cada separador entra com um pequeno deslizar
      body: FadeSlideIn(
        key: ValueKey(currentIndex),
        offset: 0.02,
        child: _buildBody(currentIndex),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: currentIndex,
        onDestinationSelected: _goTo,
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Início',
          ),
          const NavigationDestination(
            icon: Icon(Icons.favorite_border),
            selectedIcon: Icon(Icons.favorite),
            label: 'Favoritos',
          ),
          NavigationDestination(
            // Na barra oliva: contador ameixa com número bege
            icon: _bagIcon(
              Icons.shopping_bag_outlined,
              badgeColor: AppColors.ameixa,
              textColor: AppColors.bege,
            ),
            selectedIcon: _bagIcon(
              Icons.shopping_bag,
              badgeColor: AppColors.ameixa,
              textColor: AppColors.bege,
            ),
            label: 'Carrinho',
          ),
          const NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Perfil',
          ),
        ],
      ),
    );
  }

  Widget _buildBody(int currentIndex) {
    switch (currentIndex) {
      case HomeTab.inicio:
        return _buildCatalog();
      case HomeTab.favoritos:
        return _buildFavorites();
      case HomeTab.carrinho:
        return CartView(
          cart: ref.watch(cartProvider),
          auth: ref.watch(authServiceProvider),
          onBrowse: () => _goTo(HomeTab.inicio),
          onLogin: _openLogin,
          onCheckout: () => Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => const CheckoutScreen())),
        );
      default:
        // Reconstrói sozinho quando alguém entra ou sai da conta
        return ListenableBuilder(
          listenable: ref.watch(authServiceProvider),
          builder: (context, _) => _buildProfile(),
        );
    }
  }

  Widget _buildSearchField() {
    return TextField(
      style: const TextStyle(color: AppColors.ameixa),
      cursorColor: AppColors.ameixa,
      onChanged: (value) => setState(() => _searchQuery = value),
      decoration: InputDecoration(
        hintText: 'Pesquisar',
        hintStyle: const TextStyle(color: AppColors.oliva),
        prefixIcon: const Icon(Icons.search, color: AppColors.ameixa),
        filled: true,
        fillColor: AppColors.bege,
        contentPadding: const EdgeInsets.symmetric(vertical: 0),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  Widget _buildCatalog() {
    final loading = ref.watch(storeDataProvider).isLoading;
    final products = _filter(ref.watch(productsProvider));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Barra de pesquisa: fundo bege, texto ameixa
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Row(
            children: [
              Expanded(child: _buildSearchField()),
              const SizedBox(width: 8),
              _buildSortButton(),
            ],
          ),
        ),

        // Categorias: bege; a selecionada fica oliva
        SizedBox(
          height: 40,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: _categories.length,
            separatorBuilder: (context, index) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final category = _categories[index];
              final selected = _selectedCategory == category;
              return PressScale(
                child: ChoiceChip(
                  label: Text(category),
                  selected: selected,
                  backgroundColor: AppColors.bege,
                  selectedColor: AppColors.oliva,
                  showCheckmark: false,
                  side: BorderSide.none,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  labelStyle: TextStyle(
                    color: selected ? AppColors.bege : AppColors.ameixa,
                  ),
                  onSelected: (_) {
                    setState(() => _selectedCategory = category);
                  },
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 16),

        // Grelha de produtos
        Expanded(
          child: loading
              ? const Center(
                  child: CircularProgressIndicator(color: AppColors.bege),
                )
              : products.isEmpty
              ? const Center(
                  child: Text(
                    'Não encontrámos nenhum produto.',
                    style: _textoClaro,
                  ),
                )
              : _buildProductGrid(
                  products,
                  // Mudar categoria ou ordem volta a fazer a entrada animada
                  animationKey: '$_selectedCategory|${_sort.name}',
                ),
        ),
      ],
    );
  }

  /// Separador Favoritos: só os produtos com coração.
  Widget _buildFavorites() {
    final favoriteIds = ref.watch(favoritesProvider);
    final favorites = ref
        .watch(productsProvider)
        .where((p) => favoriteIds.contains(p.id))
        .toList();

    if (favorites.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.favorite_border,
                size: 64,
                color: AppColors.bege,
              ),
              const SizedBox(height: 16),
              const Text(
                'Ainda não tens favoritos.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.bege,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Toca no coração de um produto para o guardares aqui.',
                textAlign: TextAlign.center,
                style: _textoClaro,
              ),
              const SizedBox(height: 24),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.bege,
                  foregroundColor: AppColors.ameixa,
                ),
                onPressed: () => _goTo(HomeTab.inicio),
                child: const Text('Ver produtos'),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Text(
            favorites.length == 1
                ? '1 favorito'
                : '${favorites.length} favoritos',
            style: const TextStyle(
              color: AppColors.bege,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        Expanded(child: _buildProductGrid(favorites)),
      ],
    );
  }

  /// Separador Perfil: convida a entrar, ou mostra a conta.
  Widget _buildProfile() {
    final user = _auth.currentUser;
    final buttonStyle = FilledButton.styleFrom(
      backgroundColor: AppColors.bege,
      foregroundColor: AppColors.ameixa,
      minimumSize: const Size.fromHeight(52),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
    );
    final outlineStyle = OutlinedButton.styleFrom(
      foregroundColor: AppColors.bege,
      side: const BorderSide(color: AppColors.bege, width: 1.5),
      minimumSize: const Size.fromHeight(52),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
    );

    // Sem sessão iniciada
    if (user == null) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.person_outline, size: 72, color: AppColors.bege),
              const SizedBox(height: 16),
              const Text(
                'Ainda não entraste',
                style: TextStyle(
                  color: AppColors.bege,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Cria uma conta para guardares favoritos e fazeres encomendas.',
                textAlign: TextAlign.center,
                style: _textoClaro,
              ),
              const SizedBox(height: 28),
              FilledButton(
                style: buttonStyle,
                onPressed: _openSignUp,
                child: const Text('Criar conta'),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                style: outlineStyle,
                onPressed: _openLogin,
                child: const Text('Entrar'),
              ),
            ],
          ),
        ),
      );
    }

    // Com sessão iniciada
    final initial = user.name.isNotEmpty ? user.name[0].toUpperCase() : '?';
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
      children: [
        Center(
          child: CircleAvatar(
            radius: 40,
            backgroundColor: AppColors.bege,
            child: Text(
              initial,
              style: const TextStyle(
                color: AppColors.ameixa,
                fontSize: 32,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Olá, ${user.name}!',
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: AppColors.bege,
            fontSize: 22,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        Text(user.email, textAlign: TextAlign.center, style: _textoClaro),
        const SizedBox(height: 32),
        FilledButton.icon(
          style: buttonStyle,
          icon: const Icon(Icons.receipt_long_outlined),
          label: const Text('As minhas encomendas'),
          onPressed: () => Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => const OrdersScreen())),
        ),
        // Só aparece a quem é administrador (documento admins/{uid})
        if (ref.watch(isAdminProvider).value ?? false) ...[
          const SizedBox(height: 12),
          FilledButton.icon(
            style: buttonStyle,
            icon: const Icon(Icons.local_shipping_outlined),
            label: const Text('Gerir encomendas'),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const AdminOrdersScreen()),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            style: buttonStyle,
            icon: const Icon(Icons.checkroom_outlined),
            label: const Text('Gerir produtos'),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const AdminProductsScreen()),
            ),
          ),
          if (ref.watch(partnersEnabledProvider)) ...[
            const SizedBox(height: 12),
            FilledButton.icon(
              style: buttonStyle,
              icon: const Icon(Icons.how_to_reg_outlined),
              label: const Text('Aprovar parceiros'),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const PartnerRequestsScreen(),
                ),
              ),
            ),
          ],
        ],
        // Pedido de parceiro feito ao criar a conta, ainda por aprovar
        if (ref.watch(partnerStatusProvider).value ==
            PartnerStatus.pending) ...[
          const SizedBox(height: 24),
          const Text(
            'Pedido de parceiro à espera de aprovação.\n'
            'Entretanto podes comprar normalmente.',
            textAlign: TextAlign.center,
            style: _textoClaro,
          ),
        ],
        // Área do parceiro: só a parceiros aprovados (partners/{uid})
        if (ref.watch(isPartnerProvider)) ...[
          const SizedBox(height: 24),
          const Text(
            'Área do parceiro',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.bege,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            style: buttonStyle,
            icon: const Icon(Icons.storefront_outlined),
            label: const Text('Os meus produtos'),
            onPressed: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const PartnerScreen())),
          ),
        ],
        const SizedBox(height: 12),
        OutlinedButton.icon(
          style: outlineStyle,
          icon: const Icon(Icons.logout),
          label: const Text('Terminar sessão'),
          onPressed: _auth.signOut,
        ),
      ],
    );
  }

  /// Grelha usada no Início e nos Favoritos: 2 colunas no telemóvel,
  /// mais colunas em ecrãs largos (computador, na versão web).
  Widget _buildProductGrid(List<Product> products, {String? animationKey}) {
    final favoriteIds = ref.watch(favoritesProvider);
    return GridView.builder(
      key: animationKey == null ? null : ValueKey(animationKey),
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      itemCount: products.length,
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 220,
        crossAxisSpacing: 12,
        mainAxisSpacing: 16,
        childAspectRatio: 0.68,
      ),
      itemBuilder: (context, index) {
        final product = products[index];
        // Os cartões entram um a seguir ao outro
        return FadeSlideIn(
          index: index,
          child: ProductCard(
            product: product,
            isFavorite: favoriteIds.contains(product.id),
            onFavoriteTap: () => _toggleFavorite(product.id),
            onTap: () => _openDetail(product),
          ),
        );
      },
    );
  }
}
