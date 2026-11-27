import 'package:material_ui/material_ui.dart';
import '../models/product.dart';

/// Uma linha do carrinho: um produto num tamanho, com quantidade.
class CartItem {
  final Product product;
  final String size;
  int quantity;

  CartItem({required this.product, required this.size, this.quantity = 1});

  /// Preço desta linha (preço × quantidade).
  double get total => product.price * quantity;
}

/// O carrinho de compras. Os ecrãs ouvem-no e atualizam-se sozinhos
/// quando algo muda (graças ao ChangeNotifier).
///
/// Por agora vive só na memória; perde-se ao fechar a app.
class CartService extends ChangeNotifier {
  final List<CartItem> _items = [];

  /// Máximo de unidades iguais por linha.
  static const int maxQuantity = 10;

  List<CartItem> get items => List.unmodifiable(_items);

  bool get isEmpty => _items.isEmpty;

  /// Número total de peças (para o contador no saco).
  int get totalItems => _items.fold(0, (sum, item) => sum + item.quantity);

  double get totalPrice => _items.fold(0.0, (sum, item) => sum + item.total);

  String get formattedTotal => formatEuros(totalPrice);

  /// Adiciona uma peça. Se o mesmo produto no mesmo tamanho já lá estiver,
  /// aumenta a quantidade em vez de criar outra linha.
  void add(Product product, String size) {
    final existing = _find(product.id, size);
    if (existing != null) {
      if (existing.quantity < maxQuantity) existing.quantity++;
    } else {
      _items.add(CartItem(product: product, size: size));
    }
    notifyListeners();
  }

  void increment(CartItem item) {
    if (item.quantity >= maxQuantity) return;
    item.quantity++;
    notifyListeners();
  }

  /// Tira uma unidade; se chegar a zero, a linha sai do carrinho.
  void decrement(CartItem item) {
    if (item.quantity > 1) {
      item.quantity--;
    } else {
      _items.remove(item);
    }
    notifyListeners();
  }

  void remove(CartItem item) {
    _items.remove(item);
    notifyListeners();
  }

  void clear() {
    _items.clear();
    notifyListeners();
  }

  CartItem? _find(String productId, String size) {
    for (final item in _items) {
      if (item.product.id == productId && item.size == size) return item;
    }
    return null;
  }
}
