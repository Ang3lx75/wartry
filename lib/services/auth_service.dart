import 'package:material_ui/material_ui.dart';
import '../models/app_user.dart';

/// Erro com uma mensagem pronta a mostrar ao utilizador.
class AuthException implements Exception {
  final String message;
  const AuthException(this.message);

  @override
  String toString() => message;
}

/// O que qualquer sistema de contas tem de saber fazer.
///
/// Os ecrãs só falam com esta classe. Por agora usamos o [LocalAuthService];
/// quando ligares o Firebase, crias um `FirebaseAuthService` com estes
/// mesmos métodos e trocas numa só linha (no `home_screen.dart`).
abstract class AuthService extends ChangeNotifier {
  /// Quem tem a sessão iniciada, ou `null` se ninguém.
  AppUser? get currentUser;

  bool get isLoggedIn => currentUser != null;

  Future<void> signUp({
    required String name,
    required String email,
    required String password,
  });

  Future<void> signIn({required String email, required String password});

  Future<void> signOut();
}

/// Contas guardadas só na memória do telemóvel.
/// Servem para testar a interface; perdem-se ao fechar a app.
class LocalAuthService extends AuthService {
  final Map<String, _LocalAccount> _accounts = {};
  AppUser? _currentUser;

  @override
  AppUser? get currentUser => _currentUser;

  @override
  Future<void> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    final key = email.trim().toLowerCase();
    if (_accounts.containsKey(key)) {
      throw const AuthException('Já existe uma conta com este email.');
    }
    final user = AppUser(name: name.trim(), email: email.trim());
    _accounts[key] = _LocalAccount(user, password);
    _currentUser = user;
    notifyListeners();
  }

  @override
  Future<void> signIn({required String email, required String password}) async {
    final account = _accounts[email.trim().toLowerCase()];
    if (account == null || account.password != password) {
      throw const AuthException('Email ou palavra-passe errados.');
    }
    _currentUser = account.user;
    notifyListeners();
  }

  @override
  Future<void> signOut() async {
    _currentUser = null;
    notifyListeners();
  }
}

class _LocalAccount {
  final AppUser user;
  final String password;
  const _LocalAccount(this.user, this.password);
}

/// Regras dos campos, partilhadas pelos ecrãs Entrar e Criar conta.
class AuthValidators {
  static String? name(String? value) {
    if (value == null || value.trim().isEmpty) return 'Escreve o teu nome.';
    return null;
  }

  static String? email(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Escreve o teu email.';
    final valid = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v);
    if (!valid) return 'Este email não parece válido.';
    return null;
  }

  /// Mínimo de 6 caracteres (é também o mínimo do Firebase).
  static String? password(String? value) {
    if (value == null || value.isEmpty) return 'Escreve uma palavra-passe.';
    if (value.length < 6) return 'Usa pelo menos 6 caracteres.';
    return null;
  }
}
