import '../models/product.dart';
import 'mock_products.dart';

/// Erro ao gravar um produto, com uma mensagem para mostrar.
class ProductException implements Exception {
  final String message;
  const ProductException(this.message);

  @override
  String toString() => message;
}

/// Molde: qualquer sítio de onde venham produtos tem de saber "ir buscá-los".
/// Assim o ecrã não precisa de saber se vêm do Firestore ou da lista falsa.
abstract class ProductService {
  /// Todos os produtos, incluindo os escondidos (a loja filtra-os).
  Future<List<Product>> fetchProducts();

  /// Cria ou atualiza um produto (só para administradores).
  /// Um produto com `id` vazio é novo: recebe o próximo id livre e a data
  /// de hoje. Devolve o produto tal como ficou gravado.
  Future<Product> saveProduct(Product product);
}

/// Põe `createdAt` nos produtos [undated]: a data do produto de exemplo
/// com o mesmo id (os 8 iniciais, de 10/11 a 25/11/2026) ou, se não houver,
/// a data de hoje.
Future<void> fillMissingDates(
  ProductService service,
  Iterable<Product> undated,
) async {
  final mockDates = {for (final p in mockProducts) p.id: p.createdAt};
  for (final p in undated) {
    await service.saveProduct(
      p.copyWith(createdAt: mockDates[p.id] ?? DateTime.now()),
    );
  }
}

/// Produtos falsos (`mock_products.dart`), em memória. Usado nos testes
/// e quando o Firebase não está disponível.
class MockProductService implements ProductService {
  MockProductService([List<Product>? products])
    : _products = List.of(products ?? mockProducts);

  final List<Product> _products;

  @override
  Future<List<Product>> fetchProducts() async => List.unmodifiable(_products);

  @override
  Future<Product> saveProduct(Product product) async {
    if (product.id.isEmpty) {
      final saved = product.copyWith(
        id: nextProductId(_products),
        createdAt: product.createdAt ?? DateTime.now(),
      );
      _products.add(saved);
      return saved;
    }
    final i = _products.indexWhere((p) => p.id == product.id);
    if (i == -1) throw const ProductException('Este produto já não existe.');
    _products[i] = product;
    return product;
  }
}
