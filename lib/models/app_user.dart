/// Um utilizador com conta na Wartry.
class AppUser {
  /// Identificador único da conta (no Firebase é o `uid`).
  /// É a pasta onde ficam os dados dele no Firestore: `users/{id}/...`.
  final String id;
  final String name;
  final String email;

  const AppUser({required this.id, required this.name, required this.email});
}
