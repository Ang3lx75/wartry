import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:wartry/main.dart';
import 'package:wartry/services/auth_service.dart';

/// Abre a app num ecrã do tamanho de um telemóvel e vai ao separador Perfil.
Future<void> openProfile(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const MyApp());
  await tester.tap(find.text('Perfil'));
  await tester.pump();
}

Finder field(String label) => find.widgetWithText(TextFormField, label);

Future<void> fillSignUp(
  WidgetTester tester, {
  String name = 'Ana',
  String email = 'ana@exemplo.pt',
  String password = 'segredo1',
  String? confirm,
}) async {
  await tester.enterText(field('Nome'), name);
  await tester.enterText(field('Email'), email);
  await tester.enterText(field('Palavra-passe'), password);
  await tester.enterText(field('Confirmar palavra-passe'), confirm ?? password);
}

void main() {
  group('Serviço de contas (LocalAuthService)', () {
    test('criar conta inicia sessão', () async {
      final auth = LocalAuthService();
      await auth.signUp(
        name: 'Ana',
        email: 'Ana@Exemplo.pt',
        password: '123456',
      );
      expect(auth.isLoggedIn, isTrue);
      expect(auth.currentUser!.name, 'Ana');
    });

    test('não deixa repetir o email (sem ligar a maiúsculas)', () async {
      final auth = LocalAuthService();
      await auth.signUp(
        name: 'Ana',
        email: 'ana@exemplo.pt',
        password: '123456',
      );
      expect(
        () => auth.signUp(
          name: 'Outra',
          email: 'ANA@exemplo.pt',
          password: '654321',
        ),
        throwsA(isA<AuthException>()),
      );
    });

    test('entrar com palavra-passe errada falha', () async {
      final auth = LocalAuthService();
      await auth.signUp(
        name: 'Ana',
        email: 'ana@exemplo.pt',
        password: '123456',
      );
      await auth.signOut();
      expect(
        () => auth.signIn(email: 'ana@exemplo.pt', password: 'errada'),
        throwsA(isA<AuthException>()),
      );
      await auth.signIn(email: 'ana@exemplo.pt', password: '123456');
      expect(auth.isLoggedIn, isTrue);
    });

    test('recuperar palavra-passe só aceita contas que existem', () async {
      final auth = LocalAuthService();
      await auth.signUp(
        name: 'Ana',
        email: 'ana@exemplo.pt',
        password: '123456',
      );
      await auth.sendPasswordReset(email: ' ANA@exemplo.pt ');
      expect(
        () => auth.sendPasswordReset(email: 'outra@exemplo.pt'),
        throwsA(isA<AuthException>()),
      );
    });

    test('regras dos campos', () {
      expect(AuthValidators.email('ana'), isNotNull);
      expect(AuthValidators.email('ana@exemplo.pt'), isNull);
      expect(AuthValidators.password('123'), isNotNull);
      expect(AuthValidators.password('123456'), isNull);
      expect(AuthValidators.name('  '), isNotNull);
    });
  });

  testWidgets('Perfil sem sessão mostra Criar conta e Entrar', (tester) async {
    await openProfile(tester);
    expect(find.text('Ainda não entraste'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Criar conta'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'Entrar'), findsOneWidget);
  });

  testWidgets('Criar conta, ver o perfil e terminar sessão', (tester) async {
    await openProfile(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Criar conta'));
    await tester.pumpAndSettle();

    await fillSignUp(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Criar conta'));
    await tester.pumpAndSettle();

    expect(find.text('Olá, Ana!'), findsOneWidget);
    expect(find.text('ana@exemplo.pt'), findsOneWidget);
    expect(find.text('Conta criada. Bem-vindo, Ana!'), findsOneWidget);

    await tester.tap(find.text('Terminar sessão'));
    await tester.pump();
    expect(find.text('Ainda não entraste'), findsOneWidget);
  });

  testWidgets('Criar conta mostra erros nos campos', (tester) async {
    await openProfile(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Criar conta'));
    await tester.pumpAndSettle();

    // Tudo vazio
    await tester.tap(find.widgetWithText(FilledButton, 'Criar conta'));
    await tester.pump();
    expect(find.text('Escreve o teu nome.'), findsOneWidget);
    expect(find.text('Escreve o teu email.'), findsOneWidget);

    // Email mau, palavra-passe curta e confirmação diferente
    await fillSignUp(tester, email: 'ana', password: '123', confirm: 'outra');
    await tester.tap(find.widgetWithText(FilledButton, 'Criar conta'));
    await tester.pump();
    expect(find.text('Este email não parece válido.'), findsOneWidget);
    expect(find.text('Usa pelo menos 6 caracteres.'), findsOneWidget);
    expect(find.text('As palavras-passe não são iguais.'), findsOneWidget);
  });

  testWidgets('Entrar com dados errados e depois certos', (tester) async {
    await openProfile(tester);

    // Primeiro cria a conta e sai
    await tester.tap(find.widgetWithText(FilledButton, 'Criar conta'));
    await tester.pumpAndSettle();
    await fillSignUp(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Criar conta'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Terminar sessão'));
    await tester.pumpAndSettle();

    // Entrar com a palavra-passe errada
    await tester.tap(find.widgetWithText(OutlinedButton, 'Entrar'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Email'), 'ana@exemplo.pt');
    await tester.enterText(field('Palavra-passe'), 'errada');
    await tester.tap(find.widgetWithText(FilledButton, 'Entrar'));
    await tester.pumpAndSettle();
    expect(find.text('Email ou palavra-passe errados.'), findsOneWidget);

    // Agora a certa
    await tester.enterText(field('Palavra-passe'), 'segredo1');
    await tester.tap(find.widgetWithText(FilledButton, 'Entrar'));
    await tester.pumpAndSettle();
    expect(find.text('Olá, Ana!'), findsOneWidget);
  });

  testWidgets('Depois de sair, o Entrar já traz o último email', (
    tester,
  ) async {
    await openProfile(tester);

    // Sem ninguém ter entrado, o email vem vazio
    await tester.tap(find.widgetWithText(OutlinedButton, 'Entrar'));
    await tester.pumpAndSettle();
    expect(find.text('ana@exemplo.pt'), findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();

    // Cria a conta (fica com sessão) e sai
    await tester.tap(find.widgetWithText(FilledButton, 'Criar conta'));
    await tester.pumpAndSettle();
    await fillSignUp(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Criar conta'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Terminar sessão'));
    await tester.pumpAndSettle();

    // Ao voltar a entrar, o email já está escrito: só falta a palavra-passe
    await tester.tap(find.widgetWithText(OutlinedButton, 'Entrar'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: field('Email'),
        matching: find.text('ana@exemplo.pt'),
      ),
      findsOneWidget,
    );
    await tester.enterText(field('Palavra-passe'), 'segredo1');
    await tester.tap(find.widgetWithText(FilledButton, 'Entrar'));
    await tester.pumpAndSettle();
    expect(find.text('Olá, Ana!'), findsOneWidget);
  });

  testWidgets('Do Entrar dá para ir para Criar conta', (tester) async {
    await openProfile(tester);
    await tester.tap(find.widgetWithText(OutlinedButton, 'Entrar'));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(TextButton, 'Criar conta'));
    await tester.pumpAndSettle();
    expect(field('Confirmar palavra-passe'), findsOneWidget);
  });

  testWidgets('Esqueci-me da palavra-passe traz o email e volta ao Entrar', (
    tester,
  ) async {
    await openProfile(tester);
    await tester.tap(find.widgetWithText(OutlinedButton, 'Entrar'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Email'), 'ninguem@exemplo.pt');

    await tester.tap(find.text('Esqueci-me da palavra-passe'));
    await tester.pumpAndSettle();
    expect(find.text('Recuperar acesso'), findsOneWidget);
    expect(find.text('ninguem@exemplo.pt'), findsOneWidget);

    // Conta local inexistente → mostra o erro e fica no ecrã
    await tester.tap(find.widgetWithText(FilledButton, 'Enviar link'));
    await tester.pumpAndSettle();
    expect(find.text('Não há nenhuma conta com este email.'), findsOneWidget);

    // "Entrar" volta ao ecrã anterior
    await tester.tap(find.widgetWithText(TextButton, 'Entrar'));
    await tester.pumpAndSettle();
    expect(find.text('Recuperar acesso'), findsNothing);
    expect(find.widgetWithText(FilledButton, 'Entrar'), findsOneWidget);
  });
}
