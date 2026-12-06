import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Sítio onde a app guarda coisas que não se devem perder ao fechar:
/// os favoritos, o carrinho e o email da última conta que entrou.
///
/// É uma "interface": diz O QUE se pode fazer, não COMO. Assim a app usa
/// [SharedPrefsStorage] (guarda no telemóvel) e os testes usam
/// [MemoryStorage] (guarda só na memória, começa sempre vazio).
abstract class LocalStorage {
  Future<Set<String>> loadFavorites();
  Future<void> saveFavorites(Set<String> ids);

  /// Cada linha do carrinho é um mapa `{productId, size, quantity}`.
  Future<List<Map<String, dynamic>>> loadCart();
  Future<void> saveCart(List<Map<String, dynamic>> entries);

  /// Email da última conta que entrou neste aparelho (para preencher
  /// o ecrã "Entrar"). `null` se nunca ninguém entrou.
  Future<String?> loadLastEmail();
  Future<void> saveLastEmail(String email);

  /// Medidas para o recomendador de tamanhos (ver `SizeProfile.toMap`).
  /// São dados pessoais: só se guardam na conta (Firestore), nunca no
  /// aparelho. `null` se ainda não há.
  Future<Map<String, dynamic>?> loadSizeProfile();
  Future<void> saveSizeProfile(Map<String, dynamic> data);
}

/// Guarda no próprio dispositivo com o pacote `shared_preferences`.
class SharedPrefsStorage implements LocalStorage {
  static const _favoritesKey = 'favorites';
  static const _cartKey = 'cart';
  static const _lastEmailKey = 'last_email';

  @override
  Future<Set<String>> loadFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(_favoritesKey) ?? []).toSet();
  }

  @override
  Future<void> saveFavorites(Set<String> ids) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_favoritesKey, ids.toList());
  }

  @override
  Future<List<Map<String, dynamic>>> loadCart() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_cartKey);
    if (raw == null) return [];
    try {
      final decoded = jsonDecode(raw) as List;
      return decoded.cast<Map<String, dynamic>>();
    } catch (_) {
      return []; // dados estragados: começa com o carrinho vazio
    }
  }

  @override
  Future<void> saveCart(List<Map<String, dynamic>> entries) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_cartKey, jsonEncode(entries));
  }

  @override
  Future<String?> loadLastEmail() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_lastEmailKey);
  }

  @override
  Future<void> saveLastEmail(String email) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_lastEmailKey, email);
  }

  // As medidas só ficam na conta: no aparelho não se guardam.
  @override
  Future<Map<String, dynamic>?> loadSizeProfile() async => null;

  @override
  Future<void> saveSizeProfile(Map<String, dynamic> data) async {}
}

/// Guarda só na memória (útil nos testes).
class MemoryStorage implements LocalStorage {
  Set<String> _favorites = {};
  List<Map<String, dynamic>> _cart = [];
  String? _lastEmail;

  @override
  Future<Set<String>> loadFavorites() async => {..._favorites};

  @override
  Future<void> saveFavorites(Set<String> ids) async => _favorites = {...ids};

  @override
  Future<List<Map<String, dynamic>>> loadCart() async => [
    for (final e in _cart) {...e},
  ];

  @override
  Future<void> saveCart(List<Map<String, dynamic>> entries) async => _cart = [
    for (final e in entries) {...e},
  ];

  @override
  Future<String?> loadLastEmail() async => _lastEmail;

  @override
  Future<void> saveLastEmail(String email) async => _lastEmail = email;

  Map<String, dynamic>? _sizeProfile;

  @override
  Future<Map<String, dynamic>?> loadSizeProfile() async =>
      _sizeProfile == null ? null : {..._sizeProfile!};

  @override
  Future<void> saveSizeProfile(Map<String, dynamic> data) async =>
      _sizeProfile = {...data};
}
