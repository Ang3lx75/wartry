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
/// É guardado no dispositivo (ver `local_storage.dart`) através de
/// [toEntries] e [restore], para não se perder ao fechar a app.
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

  /// Converte o carrinho numa lista simples que se pode guardar.
  List<Map<String, dynamic>> toEntries() => [
        for (final item in _items)
          {
            'productId': item.product.id,
            'size': item.size,
            'quantity': item.quantity,
          },
      ];

  /// Volta a encher o carrinho a partir do que foi guardado.
  /// Produtos que já não existem na loja são ignorados.
  void restore(List<Product> products, List<Map<String, dynamic>> entries) {
    _items.clear();
    for (final entry in entries) {
      final id = entry['productId'];
      final size = entry['size'];
      final quantity = entry['quantity'];
      if (id is! String || size is! String || quantity is! int) continue;
      final matches = products.where((p) => p.id == id);
      if (matches.isEmpty || quantity < 1) continue;
      _items.add(CartItem(
        product: matches.first,
        size: size,
        quantity: quantity > maxQuantity ? maxQuantity : quantity,
      ));
    }
    notifyListeners();
  }

  CartItem? _find(String productId, String size) {
    for (final item in _items) {
      if (item.product.id == productId && item.size == size) return item;
    }
    return null;
  }
}
