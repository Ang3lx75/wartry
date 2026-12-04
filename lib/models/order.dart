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

  factory ShippingAddress.fromMap(Map<String, dynamic> data) => ShippingAddress(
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

/// Estados de uma encomenda. O cliente cria-a `pendente`; o administrador
/// avança-a no ecrã "Gerir encomendas":
/// pendente → enviada → entregue (e pode cancelar antes de ser entregue).
abstract final class OrderStatus {
  static const String pendente = 'pendente';
  static const String enviada = 'enviada';
  static const String entregue = 'entregue';
  static const String cancelada = 'cancelada';

  static const List<String> all = [pendente, enviada, entregue, cancelada];

  /// Para que estados se pode passar a partir de [status]
  /// (as mesmas regras estão no `firestore.rules`).
  static List<String> nextSteps(String status) => switch (status) {
    pendente => const [enviada, cancelada],
    enviada => const [entregue, cancelada],
    _ => const [],
  };

  static bool canChange(String from, String to) => nextSteps(from).contains(to);

  /// O cliente só pode cancelar a própria encomenda enquanto está pendente
  /// (a mesma regra está no `firestore.rules`).
  static bool customerCanCancel(String status) => status == pendente;

  /// Texto do botão que muda para [status].
  static String actionLabel(String status) => switch (status) {
    enviada => 'Marcar como enviada',
    entregue => 'Marcar como entregue',
    cancelada => 'Cancelar',
    _ => status,
  };

  /// Nome do filtro no ecrã de gestão (plural).
  static String filterLabel(String status) => switch (status) {
    pendente => 'Pendentes',
    enviada => 'Enviadas',
    entregue => 'Entregues',
    cancelada => 'Canceladas',
    _ => status,
  };

  /// Texto para mostrar ao cliente.
  static String label(String status) => switch (status) {
    pendente => 'Em preparação',
    enviada => 'Enviada',
    entregue => 'Entregue',
    cancelada => 'Cancelada',
    _ => status,
  };
}

/// Formas de pagamento: na entrega, ou online (cartão / MB WAY pelo Stripe).
/// Uma encomenda online só fica `paid` quando o servidor (Cloud Function
/// `stripeWebhook`) recebe a confirmação do Stripe; a app nunca o escreve.
abstract final class PaymentMethod {
  static const String naEntrega = 'na_entrega';
  static const String online = 'online';

  static String label(String method) => switch (method) {
    naEntrega => 'Pagamento na entrega',
    online => 'Cartão ou MB WAY (online)',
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

  /// Se já foi paga online (só o servidor muda isto).
  final bool paid;

  const Order({
    required this.id,
    required this.userId,
    required this.lines,
    required this.address,
    required this.paymentMethod,
    required this.status,
    required this.createdAt,
    this.paid = false,
  });

  /// Cópia com outro estado ou outro valor de [paid].
  Order copyWith({String? id, String? status, bool? paid}) => Order(
    id: id ?? this.id,
    userId: userId,
    lines: lines,
    address: address,
    paymentMethod: paymentMethod,
    status: status ?? this.status,
    createdAt: createdAt,
    paid: paid ?? this.paid,
  );

  bool get isOnline => paymentMethod == PaymentMethod.online;

  /// Online, ainda por pagar e pendente: mostra o botão "Pagar agora".
  bool get awaitingPayment =>
      isOnline && !paid && status == OrderStatus.pendente;

  /// O cliente só cancela se estiver pendente e não estiver paga
  /// (as mesmas regras estão no `firestore.rules`).
  bool get customerCanCancel =>
      OrderStatus.customerCanCancel(status) && !paid;

  /// Texto do pagamento, ex.: "Cartão ou MB WAY (online) · Paga".
  String get paymentLabel {
    final method = PaymentMethod.label(paymentMethod);
    if (!isOnline) return method;
    return '$method · ${paid ? 'Paga' : 'Por pagar'}';
  }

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
      paymentMethod:
          data['paymentMethod'] as String? ?? PaymentMethod.naEntrega,
      status: data['status'] as String? ?? OrderStatus.pendente,
      createdAt: createdAt,
      paid: data['paid'] as bool? ?? false,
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
    'paid': paid,
  };
}
