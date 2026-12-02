import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';

import '../models/app_user.dart';
import 'auth_service.dart';

/// Contas a sério, guardadas no Firebase Authentication.
/// Tem os mesmos métodos que o [LocalAuthService], por isso os ecrãs não mudam.
class FirebaseAuthService extends AuthService {
  final FirebaseAuth _auth;
  late final StreamSubscription<User?> _subscription;
  AppUser? _currentUser;

  FirebaseAuthService({FirebaseAuth? auth})
    : _auth = auth ?? FirebaseAuth.instance {
    _currentUser = _toAppUser(_auth.currentUser);
    // O Firebase avisa sempre que alguém entra ou sai (e lembra-se da sessão
    // mesmo depois de fechares a app).
    _subscription = _auth.authStateChanges().listen((user) {
      _currentUser = _toAppUser(user);
      notifyListeners();
    });
  }

  @override
  AppUser? get currentUser => _currentUser;

  @override
  Future<void> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final result = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      await result.user?.updateDisplayName(name.trim());
      // O nome só é gravado depois de a conta existir, por isso atualizamos à mão.
      _currentUser = AppUser(
        id: result.user!.uid,
        name: name.trim(),
        email: email.trim(),
      );
      notifyListeners();
    } on FirebaseAuthException catch (e) {
      throw AuthException(_message(e.code));
    }
  }

  @override
  Future<void> signIn({required String email, required String password}) async {
    try {
      await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      throw AuthException(_message(e.code));
    }
  }

  @override
  Future<void> sendPasswordReset({required String email}) async {
    try {
      // O email do Firebase chega em português.
      await _auth.setLanguageCode('pt');
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      // Não dizemos se a conta existe (evita que se adivinhem emails alheios).
      if (e.code == 'user-not-found') return;
      throw AuthException(_message(e.code));
    }
  }

  @override
  Future<void> signOut() => _auth.signOut();

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }

  static AppUser? _toAppUser(User? user) {
    if (user == null) return null;
    final email = user.email ?? '';
    final name = (user.displayName?.isNotEmpty ?? false)
        ? user.displayName!
        : email.split('@').first;
    return AppUser(id: user.uid, name: name, email: email);
  }

  /// Traduz os códigos de erro do Firebase para mensagens em português.
  static String _message(String code) {
    switch (code) {
      case 'email-already-in-use':
        return 'Já existe uma conta com este email.';
      case 'invalid-email':
        return 'Este email não parece válido.';
      case 'weak-password':
        return 'Palavra-passe demasiado fraca. Usa pelo menos 6 caracteres.';
      case 'invalid-credential':
      case 'wrong-password':
      case 'user-not-found':
        return 'Email ou palavra-passe errados.';
      case 'user-disabled':
        return 'Esta conta foi desativada.';
      case 'too-many-requests':
        return 'Demasiadas tentativas. Espera um pouco e tenta outra vez.';
      case 'network-request-failed':
        return 'Sem ligação à internet. Verifica a rede e tenta outra vez.';
      case 'operation-not-allowed':
        return 'O registo com email ainda não está ativo no Firebase.';
      default:
        return 'Algo correu mal ($code). Tenta outra vez.';
    }
  }
}
