import 'package:flutter_test/flutter_test.dart';

import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;
import 'package:wartry/models/product.dart';
import 'package:wartry/services/mock_products.dart';

void main() {
  group('Produto vindo do Firestore (Product.fromMap)', () {
    test('preço inteiro passa a decimal', () {
      final p = Product.fromMap('9', {
        'name': 'Boné',
        'category': 'Acessórios',
        'price': 15,
        'sizes': ['Único'],
      });
      expect(p.price, 15.0);
      expect(p.price, isA<double>());
      expect(p.sizes, ['Único']);
    });

    test('campos em falta não rebentam a app', () {
      final p = Product.fromMap('x', {});
      expect(p.id, 'x');
      expect(p.name, '');
      expect(p.sizes, isEmpty);
      expect(p.imageUrl, isNull);
    });

    test('toMap e fromMap dão o mesmo produto', () {
      final original = Product.fromMap('1', {
        'name': 'T-shirt',
        'category': 'T-shirts',
        'price': 19.9,
        'sizes': ['S', 'M'],
      });
      final map = original.toMap();
      expect(map.containsKey('imageUrl'), isFalse);

      final copia = Product.fromMap('1', map);
      expect(copia.name, original.name);
      expect(copia.price, original.price);
      expect(copia.sizes, original.sizes);
    });

    test('lê a data de criação (Timestamp ou texto)', () {
      final a = Product.fromMap('1', {
        'createdAt': Timestamp.fromDate(DateTime(2026, 11, 20)),
      });
      final b = Product.fromMap('2', {'createdAt': '2026-11-21'});
      expect(a.createdAt, DateTime(2026, 11, 20));
      expect(b.createdAt, DateTime(2026, 11, 21));
      expect(Product.fromMap('3', {}).createdAt, isNull);
    });
  });

  group('Ordenar produtos (sortProducts)', () {
    List<String> ids(ProductSort sort) =>
        sortProducts(mockProducts, sort).map((p) => p.id).toList();

    test('recomendados mantém a ordem e não mexe na lista original', () {
      expect(ids(ProductSort.recomendados), [
        '1',
        '2',
        '3',
        '4',
        '5',
        '6',
        '7',
        '8',
      ]);
    });

    test('preço crescente e decrescente', () {
      final asc = sortProducts(mockProducts, ProductSort.precoCrescente);
      expect(asc.first.price, 12.90);
      expect(asc.last.price, 49.90);
      final desc = sortProducts(mockProducts, ProductSort.precoDecrescente);
      expect(desc.first.price, 49.90);
    });

    test('novidades: mais recente primeiro; sem data vai para o fim', () {
      final products = [
        Product.fromMap('1', {'createdAt': '2026-11-01'}),
        Product.fromMap('9', {}),
        Product.fromMap('10', {}),
        Product.fromMap('2', {'createdAt': '2026-11-20'}),
      ];
      expect(sortProducts(products, ProductSort.novidades).map((p) => p.id), [
        '2',
        '1',
        '10',
        '9',
      ]);
    });
  });
}
