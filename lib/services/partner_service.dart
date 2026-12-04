/// Estado de uma conta em relação a ser parceiro (dono de peças).
enum PartnerStatus {
  /// Conta normal de comprador.
  none,

  /// Escolheu "Parceiro" ao criar a conta; espera que o administrador aprove.
  pending,

  /// Parceiro aprovado: pode gerir as suas peças. Continua a poder comprar.
  approved,
}

/// Um pedido para ser parceiro, à espera de aprovação.
class PartnerRequest {
  final String uid;
  final String name;
  final String email;
  final DateTime createdAt;

  const PartnerRequest({
    required this.uid,
    required this.name,
    required this.email,
    required this.createdAt,
  });
}

/// Erro com uma mensagem pronta a mostrar ao utilizador.
class PartnerException implements Exception {
  final String message;
  const PartnerException(this.message);

  @override
  String toString() => message;
}

/// Contas de parceiro: pedido ao criar conta e aprovação pelo administrador.
abstract class PartnerService {
  /// Estado da conta (comprador, pedido pendente ou parceiro aprovado).
  Future<PartnerStatus> status(String uid);

  /// Pede para a conta ser parceira (fica pendente).
  Future<void> request({
    required String uid,
    required String name,
    required String email,
  });

  /// Pedidos pendentes, mais antigos primeiro (só administradores).
  Future<List<PartnerRequest>> fetchRequests();

  /// Aprova o pedido (só administradores).
  Future<void> approve(String uid);

  /// Recusa o pedido: a conta fica de comprador (só administradores).
  Future<void> reject(String uid);
}

/// Parceiros só na memória (testes e sem Firebase).
class LocalPartnerService implements PartnerService {
  final Map<String, PartnerStatus> _status = {};
  final Map<String, PartnerRequest> _requests = {};

  /// [approvedIds]: contas que já são parceiras desde o início (nos testes).
  LocalPartnerService({Set<String> approvedIds = const {}}) {
    for (final id in approvedIds) {
      _status[id] = PartnerStatus.approved;
    }
  }

  @override
  Future<PartnerStatus> status(String uid) async =>
      _status[uid] ?? PartnerStatus.none;

  @override
  Future<void> request({
    required String uid,
    required String name,
    required String email,
  }) async {
    if (_status.containsKey(uid)) return;
    _status[uid] = PartnerStatus.pending;
    _requests[uid] = PartnerRequest(
      uid: uid,
      name: name.trim(),
      email: email.trim(),
      createdAt: DateTime.now(),
    );
  }

  @override
  Future<List<PartnerRequest>> fetchRequests() async =>
      _requests.values.toList()
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

  @override
  Future<void> approve(String uid) async {
    if (_requests.remove(uid) == null) {
      throw const PartnerException('Este pedido já não existe.');
    }
    _status[uid] = PartnerStatus.approved;
  }

  @override
  Future<void> reject(String uid) async {
    if (_requests.remove(uid) == null) {
      throw const PartnerException('Este pedido já não existe.');
    }
    _status.remove(uid);
  }
}
