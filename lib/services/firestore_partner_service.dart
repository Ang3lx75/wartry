import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import 'partner_service.dart';

/// Parceiros no Firestore: documento `partners/{uid}` com
/// `status` (`pendente` ou `aprovado`), `name`, `email` e `createdAt`.
///
/// Quem escolhe "Parceiro" ao criar conta cria o seu documento `pendente`;
/// só o administrador o passa a `aprovado` (ou o apaga, ao recusar).
/// Um documento sem `status` (criado à mão na consola) conta como aprovado.
class FirestorePartnerService implements PartnerService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _partners =>
      _db.collection('partners');

  static const _timeout = Duration(seconds: 10);

  @override
  Future<PartnerStatus> status(String uid) async {
    try {
      final doc = await _partners.doc(uid).get().timeout(_timeout);
      if (!doc.exists) return PartnerStatus.none;
      return doc.data()?['status'] == 'pendente'
          ? PartnerStatus.pending
          : PartnerStatus.approved;
    } catch (e) {
      // Sem permissão ou sem internet: fica como comprador.
      debugPrint('Falhou ver se é parceiro: $e');
      return PartnerStatus.none;
    }
  }

  @override
  Future<void> request({
    required String uid,
    required String name,
    required String email,
  }) async {
    try {
      await _partners
          .doc(uid)
          .set({
            'status': 'pendente',
            'name': name.trim(),
            'email': email.trim(),
            'createdAt': FieldValue.serverTimestamp(),
          })
          .timeout(_timeout);
    } catch (e) {
      debugPrint('Falhou pedir conta de parceiro: $e');
      throw const PartnerException(
        'Não foi possível enviar o pedido de parceiro.',
      );
    }
  }

  @override
  Future<List<PartnerRequest>> fetchRequests() async {
    try {
      final snap = await _partners
          .where('status', isEqualTo: 'pendente')
          .get()
          .timeout(_timeout);
      return [
        for (final doc in snap.docs)
          PartnerRequest(
            uid: doc.id,
            name: doc.data()['name'] as String? ?? '',
            email: doc.data()['email'] as String? ?? '',
            createdAt:
                (doc.data()['createdAt'] as Timestamp?)?.toDate() ??
                DateTime.now(),
          ),
      ]..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    } catch (e) {
      debugPrint('Falhou ler os pedidos de parceiro: $e');
      throw const PartnerException('Não foi possível carregar os pedidos.');
    }
  }

  @override
  Future<void> approve(String uid) async {
    try {
      await _partners
          .doc(uid)
          .update({
            'status': 'aprovado',
            'approvedAt': FieldValue.serverTimestamp(),
          })
          .timeout(_timeout);
    } catch (e) {
      debugPrint('Falhou aprovar parceiro: $e');
      throw const PartnerException('Não foi possível aprovar o pedido.');
    }
  }

  @override
  Future<void> reject(String uid) async {
    try {
      await _partners.doc(uid).delete().timeout(_timeout);
    } catch (e) {
      debugPrint('Falhou recusar parceiro: $e');
      throw const PartnerException('Não foi possível recusar o pedido.');
    }
  }
}
