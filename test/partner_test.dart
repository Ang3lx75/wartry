import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:wartry/main.dart';
import 'package:wartry/services/auth_service.dart';
import 'package:wartry/services/order_service.dart';
import 'package:wartry/services/partner_service.dart';

void main() {
  group('LocalPartnerService', () {
    test('pedido fica pendente até ser aprovado', () async {
      final service = LocalPartnerService();
      expect(await service.status('p1'), PartnerStatus.none);

      await service.request(uid: 'p1', name: 'Rui', email: 'rui@exemplo.pt');
      expect(await service.status('p1'), PartnerStatus.pending);
      expect((await service.fetchRequests()).single.name, 'Rui');

      await service.approve('p1');
      expect(await service.status('p1'), PartnerStatus.approved);
      expect(await service.fetchRequests(), isEmpty);
    });

    test('recusar volta a comprador', () async {
      final service = LocalPartnerService();
      await service.request(uid: 'p1', name: 'Rui', email: 'rui@exemplo.pt');
      await service.reject('p1');
      expect(await service.status('p1'), PartnerStatus.none);
      expect(() => service.approve('p1'), throwsA(isA<PartnerException>()));
    });
  });

  void bigScreen(WidgetTester tester) {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
  }

  group('Criar conta: Comprador ou Parceiro', () {
    Future<(LocalAuthService, LocalPartnerService)> openSignUp(
      WidgetTester tester, {
      bool enabled = true,
    }) async {
      bigScreen(tester);
      final auth = LocalAuthService();
      final partners = LocalPartnerService();
      await tester.pumpWidget(
        MyApp(auth: auth, partners: partners, partnersEnabled: enabled),
      );
      await tester.pump();
      await tester.tap(find.text('Perfil'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Criar conta').first);
      await tester.pumpAndSettle();
      return (auth, partners);
    }

    Future<void> fillAndSubmit(WidgetTester tester) async {
      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), 'Rita');
      await tester.enterText(fields.at(1), 'rita@exemplo.pt');
      await tester.enterText(fields.at(2), 'segredo123');
      await tester.enterText(fields.at(3), 'segredo123');
      await tester.tap(find.widgetWithText(FilledButton, 'Criar conta'));
      await tester.pumpAndSettle();
    }

    testWidgets('desligado: não aparece a escolha', (tester) async {
      await openSignUp(tester, enabled: false);
      expect(find.text('Comprador'), findsNothing);
      expect(find.text('Parceiro'), findsNothing);
    });

    testWidgets('por omissão é comprador', (tester) async {
      final (auth, partners) = await openSignUp(tester);
      expect(find.text('Comprador'), findsOneWidget);
      expect(find.text('Parceiro'), findsOneWidget);

      await fillAndSubmit(tester);
      expect(await partners.status(auth.currentUser!.id), PartnerStatus.none);
      expect(find.text('Área do parceiro'), findsNothing);
    });

    testWidgets('escolher Parceiro cria um pedido pendente', (tester) async {
      final (auth, partners) = await openSignUp(tester);
      await tester.tap(find.text('Parceiro'));
      await tester.pumpAndSettle();
      await fillAndSubmit(tester);

      expect(
        await partners.status(auth.currentUser!.id),
        PartnerStatus.pending,
      );
      // No Perfil: aviso de pendente, ainda sem área do parceiro
      expect(find.textContaining('à espera de aprovação'), findsWidgets);
      expect(find.text('Área do parceiro'), findsNothing);
      expect(find.text('As minhas encomendas'), findsOneWidget);
    });
  });

  group('Perfil', () {
    Future<LocalPartnerService> signedIn(
      WidgetTester tester, {
      bool partner = false,
      bool admin = false,
      bool enabled = true,
    }) async {
      bigScreen(tester);
      final auth = LocalAuthService();
      await auth.signUp(
        name: 'Rita',
        email: 'rita@exemplo.pt',
        password: 'segredo123',
      );
      final uid = auth.currentUser!.id;
      final partners = LocalPartnerService(approvedIds: partner ? {uid} : {});
      await partners.request(uid: 'novo', name: 'Rui', email: 'rui@exemplo.pt');
      await tester.pumpWidget(
        MyApp(
          auth: auth,
          partners: partners,
          partnersEnabled: enabled,
          orders: LocalOrderService(adminIds: admin ? {uid} : {}),
        ),
      );
      await tester.pump();
      await tester.tap(find.text('Perfil'));
      await tester.pumpAndSettle();
      return partners;
    }

    testWidgets('desligado: parceiro e admin não veem nada de parceiros', (
      tester,
    ) async {
      await signedIn(tester, partner: true, admin: true, enabled: false);
      expect(find.text('Gerir encomendas'), findsOneWidget);
      expect(find.text('Aprovar parceiros'), findsNothing);
      expect(find.text('Área do parceiro'), findsNothing);
    });

    testWidgets('comprador não vê a área do parceiro', (tester) async {
      await signedIn(tester);
      expect(find.text('As minhas encomendas'), findsOneWidget);
      expect(find.text('Área do parceiro'), findsNothing);
      expect(find.text('Aprovar parceiros'), findsNothing);
    });

    testWidgets('parceiro aprovado vê a área e continua a comprar', (
      tester,
    ) async {
      await signedIn(tester, partner: true);
      expect(find.text('As minhas encomendas'), findsOneWidget);
      expect(find.text('Área do parceiro'), findsOneWidget);

      await tester.tap(find.text('Os meus produtos'));
      await tester.pumpAndSettle();
      expect(find.text('Ainda não tens peças na loja.'), findsOneWidget);
    });

    testWidgets('administrador aprova um pedido', (tester) async {
      final partners = await signedIn(tester, admin: true);
      await tester.tap(find.text('Aprovar parceiros'));
      await tester.pumpAndSettle();

      expect(find.text('Rui'), findsOneWidget);
      await tester.tap(find.text('Aprovar'));
      await tester.pumpAndSettle();

      expect(await partners.status('novo'), PartnerStatus.approved);
      expect(
        find.text('Não há pedidos de parceiro por aprovar.'),
        findsOneWidget,
      );
    });

    testWidgets('administrador recusa com confirmação', (tester) async {
      final partners = await signedIn(tester, admin: true);
      await tester.tap(find.text('Aprovar parceiros'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Recusar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Recusar pedido'));
      await tester.pumpAndSettle();

      expect(await partners.status('novo'), PartnerStatus.none);
    });
  });
}
