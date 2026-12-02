import 'product.dart';

/// Uma peça dentro de uma encomenda. Guarda nome e preço do momento da
/// compra, para a encomenda não mudar se o produto mudar depois na loja.
class OrderLine {
  final String productId;
  final String name;
  final String size;
  final int quantity;
  final double unitPrice;

  const OrderLine({
    required this.productId,
    required this.name,
    required this.size,
    required this.quantity,
    required this.unitPrice,
  });

  double get total => unitPrice * quantity;

  factory OrderLine.fromMap(Map<String, dynamic> data) => OrderLine(
        productId: data['productId'] as String? ?? '',
        name: data['name'] as String? ?? '',
        size: data['size'] as String? ?? '',
        quantity: (data['quantity'] as num? ?? 0).toInt(),
        unitPrice: (data['unitPrice'] as num? ?? 0).toDouble(),
      );

  Map<String, dynamic> toMap() => {
        'productId': productId,
        'name': name,
        'size': size,
        'quantity': quantity,
        'unitPrice': unitPrice,
      };
}

/// Morada de entrega.
class ShippingAddress {
  final String name;
  final String street;
  final String postalCode;
  final String city;
  final String phone;

  const ShippingAddress({
    required this.name,
    required this.street,
    required this.postalCode,
    required this.city,
    required this.phone,
  });

  factory ShippingAddress.fromMap(Map<String, dynamic> data) =>
      ShippingAddress(
        name: data['name'] as String? ?? '',
        street: data['street'] as String? ?? '',
        postalCode: data['postalCode'] as String? ?? '',
        city: data['city'] as String? ?? '',
        phone: data['phone'] as String? ?? '',
      );

  Map<String, dynamic> toMap() => {
        'name': name,
        'street': street,
        'postalCode': postalCode,
        'city': city,
        'phone': phone,
      };
}

/// Estados de uma encomenda. Por agora a app só cria `pendente`;
/// os outros mudam-se na consola do Firebase.
abstract final class OrderStatus {
  static const String pendente = 'pendente';
  static const String enviada = 'enviada';
  static const String entregue = 'entregue';
  static const String cancelada = 'cancelada';

  /// Texto para mostrar ao cliente.
  static String label(String status) => switch (status) {
        pendente => 'Em preparação',
        enviada => 'Enviada',
        entregue => 'Entregue',
        cancelada => 'Cancelada',
        _ => status,
      };
}

/// Formas de pagamento. Ainda não há pagamentos online:
/// só pagamento na entrega.
abstract final class PaymentMethod {
  static const String naEntrega = 'na_entrega';

  static String label(String method) => switch (method) {
        naEntrega => 'Pagamento na entrega',
        _ => method,
      };
}

/// Uma encomenda feita por um cliente.
class Order {
  final String id;
  final String userId;
  final List<OrderLine> lines;
  final ShippingAddress address;
  final String paymentMethod;
  final String status;
  final DateTime createdAt;

  const Order({
    required this.id,
    required this.userId,
    required this.lines,
    required this.address,
    required this.paymentMethod,
    required this.status,
    required this.createdAt,
  });

  int get totalItems => lines.fold(0, (sum, l) => sum + l.quantity);

  double get total => lines.fold(0.0, (sum, l) => sum + l.total);

  String get formattedTotal => formatEuros(total);

  /// Número curto para mostrar ao cliente, ex.: "#A1B2C3".
  String get shortId =>
      '#${(id.length > 6 ? id.substring(0, 6) : id).toUpperCase()}';

  /// Data no formato português, ex.: "02/12/2026".
  String get formattedDate {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(createdAt.day)}/${two(createdAt.month)}/${createdAt.year}';
  }

  /// `createdAt` vem à parte porque no Firestore é um `Timestamp`.
  factory Order.fromMap(
    String id,
    Map<String, dynamic> data, {
    required DateTime createdAt,
  }) {
    return Order(
      id: id,
      userId: data['userId'] as String? ?? '',
      lines: [
        for (final l in data['lines'] as List? ?? const [])
          if (l is Map) OrderLine.fromMap(Map<String, dynamic>.from(l)),
      ],
      address: ShippingAddress.fromMap(
        Map<String, dynamic>.from(data['address'] as Map? ?? const {}),
      ),
      paymentMethod: data['paymentMethod'] as String? ?? PaymentMethod.naEntrega,
      status: data['status'] as String? ?? OrderStatus.pendente,
      createdAt: createdAt,
    );
  }

  /// Campos que se guardam (sem `id` nem `createdAt`, que o serviço trata).
  Map<String, dynamic> toMap() => {
        'userId': userId,
        'lines': [for (final l in lines) l.toMap()],
        'address': address.toMap(),
        'paymentMethod': paymentMethod,
        'status': status,
        'total': total,
      };
}
