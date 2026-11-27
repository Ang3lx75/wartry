class Product {
  final String id;
  final String name;
  final String category;
  final double price;
  final List<String> sizes;

  /// Fica vazio por agora. Mais tarde vai ser o link da imagem no Firebase Storage.
  final String? imageUrl;

  const Product({
    required this.id,
    required this.name,
    required this.category,
    required this.price,
    required this.sizes,
    this.imageUrl,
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
    );
  }

  /// O contrário: transforma o Produto nos campos que se guardam no Firestore.
  Map<String, dynamic> toMap() => {
        'name': name,
        'category': category,
        'price': price,
        'sizes': sizes,
        if (imageUrl != null) 'imageUrl': imageUrl,
      };

  /// Preço no formato português, por exemplo "29,90 €".
  String get formattedPrice => formatEuros(price);
}

/// Escreve um valor em euros no formato português, por exemplo "29,90 €".
String formatEuros(double value) =>
    '${value.toStringAsFixed(2).replaceAll('.', ',')} €';
