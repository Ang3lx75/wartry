import 'package:material_ui/material_ui.dart';
import '../models/product.dart';
import '../services/product_service.dart';
import '../theme/app_colors.dart';
import '../widgets/product_card.dart';
import '../services/auth_service.dart';
import '../services/cart_service.dart';
import 'auth_screens.dart';
import 'cart_view.dart';
import 'product_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  final AuthService? auth;

  /// De onde vêm os produtos: Firestore (main.dart) ou, nos testes, a lista falsa.
  final ProductService? products;

  const HomeScreen({super.key, this.auth, this.products});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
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

  int _currentIndex = 0;
  String _selectedCategory = 'Todos';
  String _searchQuery = '';
  final Set<String> _favoriteIds = {};

  // Sistema de contas: vem do main.dart (Firebase) ou, nos testes, é local.
  late final AuthService _auth = widget.auth ?? LocalAuthService();

  // Carrinho de compras (partilhado com o ecrã de detalhe)
  final CartService _cart = CartService();

  // Produtos da loja: começam vazios e chegam do serviço ao abrir o ecrã.
  late final ProductService _productService =
      widget.products ?? MockProductService();
  List<Product> _products = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  Future<void> _loadProducts() async {
    final result = await _productService.fetchProducts();
    if (!mounted) return; // o ecrã pode ter fechado entretanto
    setState(() {
      _products = result;
      _loading = false;
    });
  }

  @override
  void dispose() {
    _auth.dispose();
    _cart.dispose();
    super.dispose();
  }

  void _openCart() => setState(() => _currentIndex = 2);

  /// Ícone do saco com o número de peças por cima (se houver alguma).
  Widget _bagIcon(IconData icon, {required Color badgeColor, required Color textColor}) {
    return ListenableBuilder(
      listenable: _cart,
      builder: (context, _) {
        final count = _cart.totalItems;
        return Badge(
          isLabelVisible: count > 0,
          label: Text('$count'),
          backgroundColor: badgeColor,
          textColor: textColor,
          child: Icon(icon),
        );
      },
    );
  }

  void _openLogin() => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => LoginScreen(auth: _auth)),
      );

  void _openSignUp() => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => SignUpScreen(auth: _auth)),
      );

  /// Produtos depois de aplicar a categoria e a pesquisa.
  List<Product> get _filteredProducts {
    return _products.where((product) {
      final matchesCategory =
          _selectedCategory == 'Todos' || product.category == _selectedCategory;
      final matchesSearch =
          product.name.toLowerCase().contains(_searchQuery.toLowerCase());
      return matchesCategory && matchesSearch;
    }).toList();
  }

  void _toggleFavorite(String productId) {
    setState(() {
      if (_favoriteIds.contains(productId)) {
        _favoriteIds.remove(productId);
      } else {
        _favoriteIds.add(productId);
      }
    });
  }

  void _openDetail(Product product) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => ProductDetailScreen(
          product: product,
          isFavorite: _favoriteIds.contains(product.id),
          onFavoriteTap: () => _toggleFavorite(product.id),
          cart: _cart,
          onOpenCart: _openCart,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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
      body: _buildBody(),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          setState(() => _currentIndex = index);
        },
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

  Widget _buildBody() {
    switch (_currentIndex) {
      case 0:
        return _buildCatalog();
      case 1:
        return _buildFavorites();
      case 2:
        return CartView(
          cart: _cart,
          auth: _auth,
          onBrowse: () => setState(() => _currentIndex = 0),
          onLogin: _openLogin,
        );
      default:
        // Reconstrói sozinho quando alguém entra ou sai da conta
        return ListenableBuilder(
          listenable: _auth,
          builder: (context, _) => _buildProfile(),
        );
    }
  }

  Widget _buildCatalog() {
    final products = _filteredProducts;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Barra de pesquisa: fundo bege, texto ameixa
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: TextField(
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
              return ChoiceChip(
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
              );
            },
          ),
        ),
        const SizedBox(height: 16),

        // Grelha de produtos
        Expanded(
          child: _loading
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
              : _buildProductGrid(products),
        ),
      ],
    );
  }

  /// Separador Favoritos: só os produtos com coração.
  Widget _buildFavorites() {
    final favorites =
        _products.where((p) => _favoriteIds.contains(p.id)).toList();

    if (favorites.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.favorite_border, size: 64, color: AppColors.bege),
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
                onPressed: () => setState(() => _currentIndex = 0),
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
        OutlinedButton.icon(
          style: outlineStyle,
          icon: const Icon(Icons.logout),
          label: const Text('Terminar sessão'),
          onPressed: _auth.signOut,
        ),
      ],
    );
  }

  /// Grelha de 2 colunas usada no Início e nos Favoritos.
  Widget _buildProductGrid(List<Product> products) {
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      itemCount: products.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 16,
        childAspectRatio: 0.68,
      ),
      itemBuilder: (context, index) {
        final product = products[index];
        return ProductCard(
          product: product,
          isFavorite: _favoriteIds.contains(product.id),
          onFavoriteTap: () => _toggleFavorite(product.id),
          onTap: () => _openDetail(product),
        );
      },
    );
  }
}