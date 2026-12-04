import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;

class Product {
  final String id;
  final String name;
  final String category;
  final double price;
  final List<String> sizes;

  /// Fica vazio por agora. Mais tarde vai ser o link da imagem no Firebase Storage.
  final String? imageUrl;

  /// Quando o produto entrou na loja (para ordenar por "Novidades").
  /// Pode faltar nos produtos antigos do Firestore.
  final DateTime? createdAt;

  const Product({
    required this.id,
    required this.name,
    required this.category,
    required this.price,
    required this.sizes,
    this.imageUrl,
    this.createdAt,
  });

  /// Cria um Produto a partir de um documento do Firestore.
  /// O `id` é o nome do documento; `data` são os campos lá dentro.
  factory Product.fromMap(String id, Map<String, dynamic> data) {
    return Product(
      id: id,
      name: data['name'] as String? ?? '',
      category: data['category'] as String? ?? '',
      // No Firestore um número pode vir como inteiro (30) ou decimal (29.9).
      price: (data['price'] as num? ?? 0).toDouble(),
      sizes: List<String>.from(data['sizes'] as List? ?? const []),
      imageUrl: data['imageUrl'] as String?,
      createdAt: _readDate(data['createdAt']),
    );
  }

  /// O contrário: transforma o Produto nos campos que se guardam no Firestore.
  Map<String, dynamic> toMap() => {
    'name': name,
    'category': category,
    'price': price,
    'sizes': sizes,
    if (imageUrl != null) 'imageUrl': imageUrl,
    // O Firestore guarda um DateTime como data (Timestamp).
    if (createdAt != null) 'createdAt': createdAt,
  };

  /// Preço no formato português, por exemplo "29,90 €".
  String get formattedPrice => formatEuros(price);
}

/// Lê uma data do Firestore: Timestamp, DateTime ou texto "2026-11-25".
DateTime? _readDate(Object? value) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  if (value is String) return DateTime.tryParse(value);
  return null;
}

/// Formas de ordenar a lista de produtos na loja.
enum ProductSort {
  recomendados('Recomendados'),
  precoCrescente('Preço: mais baixo'),
  precoDecrescente('Preço: mais alto'),
  novidades('Novidades');

  const ProductSort(this.label);
  final String label;
}

/// Devolve uma cópia de [products] ordenada por [sort] (não mexe na original).
/// "Recomendados" mantém a ordem da loja. Em "Novidades", os produtos sem
/// data ficam no fim; entre eles, o id mais alto (o mais recente) vem primeiro.
List<Product> sortProducts(List<Product> products, ProductSort sort) {
  final sorted = List<Product>.of(products);
  switch (sort) {
    case ProductSort.recomendados:
      break;
    case ProductSort.precoCrescente:
      sorted.sort((a, b) => a.price.compareTo(b.price));
    case ProductSort.precoDecrescente:
      sorted.sort((a, b) => b.price.compareTo(a.price));
    case ProductSort.novidades:
      sorted.sort((a, b) {
        final da = a.createdAt, db = b.createdAt;
        if (da != null && db != null && da != db) return db.compareTo(da);
        if (da != null && db == null) return -1;
        if (da == null && db != null) return 1;
        return _compareIds(b.id, a.id);
      });
  }
  return sorted;
}

/// Compara ids como números quando dá ("10" depois de "9"), senão como texto.
int _compareIds(String a, String b) {
  final na = int.tryParse(a), nb = int.tryParse(b);
  if (na != null && nb != null) return na.compareTo(nb);
  return a.compareTo(b);
}

/// Escreve um valor em euros no formato português, por exemplo "29,90 €".
String formatEuros(double value) =>
    '${value.toStringAsFixed(2).replaceAll('.', ',')} €';
