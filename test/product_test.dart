import 'package:flutter_test/flutter_test.dart';

import 'package:wartry/models/product.dart';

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
  });
}
