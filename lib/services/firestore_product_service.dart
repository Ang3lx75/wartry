import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/product.dart';
import 'mock_products.dart';
import 'product_service.dart';

/// Produtos guardados no Firestore, na coleção `products`.
/// Cada documento chama-se como o id do produto ("1", "2", ...).
class FirestoreProductService implements ProductService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _collection =>
      _db.collection('products');

  @override
  Future<List<Product>> fetchProducts() async {
    try {
      final snapshot = await _collection.get().timeout(
        const Duration(seconds: 8),
      );

      if (snapshot.docs.isEmpty) {
        // Base de dados vazia: só em modo de desenvolvimento enchemos
        // a coleção com os 8 produtos falsos, para não teres de os escrever à mão.
        if (kDebugMode) await _seed();
        return mockProducts;
      }

      final products =
          snapshot.docs
              .map((doc) => Product.fromMap(doc.id, doc.data()))
              .toList()
            ..sort((a, b) => compareProductIds(a.id, b.id));
      return products;
    } catch (e) {
      // Sem internet, base de dados por criar, regras a bloquear...
      // A loja continua a abrir com os produtos falsos.
      debugPrint('Não foi possível ler os produtos do Firestore: $e');
      return mockProducts;
    }
  }

  @override
  Future<Product> saveProduct(Product product) async {
    try {
      if (product.id.isEmpty) {
        // Produto novo: o id é o maior que existe + 1 ("9", "10", ...).
        // Lê do servidor para não reutilizar um id (há só um administrador).
        final snapshot = await _collection
            .get(const GetOptions(source: Source.server))
            .timeout(const Duration(seconds: 10));
        final existing = snapshot.docs.map(
          (doc) => Product.fromMap(doc.id, doc.data()),
        );
        final saved = product.copyWith(
          id: nextProductId([...existing, ...mockProducts]),
          createdAt: product.createdAt ?? DateTime.now(),
        );
        await _collection
            .doc(saved.id)
            .set(saved.toMap())
            .timeout(const Duration(seconds: 10));
        return saved;
      }
      // Atualizar: `set` com merge não apaga campos que a app não conhece.
      await _collection
          .doc(product.id)
          .set(product.toMap(), SetOptions(merge: true))
          .timeout(const Duration(seconds: 10));
      return product;
    } on FirebaseException catch (e) {
      debugPrint('Não foi possível gravar o produto: $e');
      throw ProductException(
        e.code == 'permission-denied'
            ? 'Sem permissão: só o administrador pode mudar produtos.'
            : 'Não deu para gravar. Tenta outra vez.',
      );
    } on TimeoutException {
      throw const ProductException(
        'Sem resposta do servidor. Verifica a internet.',
      );
    }
  }

  /// Escreve os produtos falsos no Firestore (tudo de uma vez).
  Future<void> _seed() async {
    try {
      final batch = _db.batch();
      for (final p in mockProducts) {
        batch.set(_collection.doc(p.id), p.toMap());
      }
      await batch.commit().timeout(const Duration(seconds: 8));
      debugPrint(
        'Firestore: coleção "products" preenchida com '
        '${mockProducts.length} produtos.',
      );
    } catch (e) {
      debugPrint('Não foi possível preencher o Firestore: $e');
    }
  }
}
