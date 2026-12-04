import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

import '../models/order.dart';

/// Erro ao pagar, com uma mensagem para mostrar ao cliente.
class PaymentException implements Exception {
  final String message;
  const PaymentException(this.message);

  @override
  String toString() => message;
}

/// Molde: como se paga uma encomenda online (Stripe ou a fingir).
abstract class PaymentService {
  /// Se há pagamentos online (sem Firebase não há servidor para os fazer).
  bool get available;

  /// Abre a página de pagamento da encomenda [order] (já gravada, com
  /// `paymentMethod: online`). A encomenda só fica paga quando o servidor
  /// recebe a confirmação do Stripe — não quando esta função acaba.
  Future<void> payOrder(Order order);
}

/// Endereço do servidor de pagamentos (pasta `payments/`, no Netlify).
const String paymentsServer = 'https://wartry-pagamentos.netlify.app';

/// Pagamentos com o Stripe: o servidor no Netlify (`/api/checkout`) cria a
/// página de pagamento (com os preços da loja) e a app abre-a.
/// O servidor sabe quem é o cliente pelo token da sessão do Firebase.
class StripePaymentService implements PaymentService {
  final http.Client _client;
  final Future<String?> Function() _idToken;

  StripePaymentService({
    http.Client? client,
    Future<String?> Function()? idToken,
  }) : _client = client ?? http.Client(),
       _idToken =
           idToken ??
           (() async => FirebaseAuth.instance.currentUser?.getIdToken());

  @override
  bool get available => true;

  @override
  Future<void> payOrder(Order order) async {
    final token = await _idToken();
    if (token == null) {
      throw const PaymentException('Tens de entrar na tua conta.');
    }

    final String url;
    try {
      final response = await _client
          .post(
            Uri.parse('$paymentsServer/api/checkout'),
            headers: {
              'Authorization': 'Bearer $token',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({'orderId': order.id}),
          )
          .timeout(const Duration(seconds: 20));
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode != 200) {
        debugPrint(
          'Pagamento recusado: ${response.statusCode} ${data['error']}',
        );
        // Erros 4xx trazem uma mensagem em português para o cliente.
        throw PaymentException(
          response.statusCode < 500 && data['error'] is String
              ? data['error'] as String
              : 'Não foi possível abrir o pagamento. Tenta outra vez.',
        );
      }
      url = data['url'] as String;
    } on PaymentException {
      rethrow;
    } catch (e) {
      debugPrint('Falhou criar o pagamento: $e');
      throw const PaymentException(
        'Não foi possível abrir o pagamento. Verifica a internet.',
      );
    }

    // No site abre no mesmo separador (o Stripe volta ao site no fim);
    // no telemóvel abre no navegador.
    final opened = await launchUrl(
      Uri.parse(url),
      mode: kIsWeb
          ? LaunchMode.platformDefault
          : LaunchMode.externalApplication,
      webOnlyWindowName: '_self',
    );
    if (!opened) {
      throw const PaymentException('Não foi possível abrir o pagamento.');
    }
  }
}

/// Sem Firebase (testes, modo local): não há pagamentos online.
/// Guarda os pedidos em [requested] para os testes verem.
class LocalPaymentService implements PaymentService {
  @override
  final bool available;

  LocalPaymentService({this.available = false});

  final List<String> requested = [];

  @override
  Future<void> payOrder(Order order) async {
    if (!available) {
      throw const PaymentException('Pagamentos online indisponíveis.');
    }
    requested.add(order.id);
  }
}
