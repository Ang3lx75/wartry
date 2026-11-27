import '../models/product.dart';
import 'mock_products.dart';

/// Molde: qualquer sítio de onde venham produtos tem de saber "ir buscá-los".
/// Assim o ecrã não precisa de saber se vêm do Firestore ou da lista falsa.
abstract class ProductService {
  Future<List<Product>> fetchProducts();
}

/// Produtos falsos (`mock_products.dart`). Usado nos testes
/// e quando o Firebase não está disponível.
class MockProductService implements ProductService {
  @override
  Future<List<Product>> fetchProducts() async => mockProducts;
}
