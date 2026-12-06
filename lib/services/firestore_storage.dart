import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import 'local_storage.dart';

/// Guarda favoritos e carrinho de uma conta no Firestore:
/// - `users/{uid}/favorites/{productId}` → `{productId}`
/// - `users/{uid}/cart/{productId}_{size}` → `{productId, size, quantity}`
///
/// As regras (`firestore.rules`) só deixam o próprio dono ler e escrever.
/// Cada gravação só envia as diferenças (põe o que é novo, apaga o que saiu).
class FirestoreStorage implements LocalStorage {
  final String uid;
  final FirebaseFirestore _db;

  /// Ids que estão na nuvem. `null` = ainda não se conseguiu ler; nesse caso
  /// grava-se sem apagar nada, para nunca perder dados por engano.
  Set<String>? _favoriteDocs;
  Set<String>? _cartDocs;

  // O último email é do aparelho, não da conta: fica sempre no
  // armazenamento local (`localStorageProvider`), nunca aqui.
  @override
  Future<String?> loadLastEmail() async => null;

  @override
  Future<void> saveLastEmail(String email) async {}

  FirestoreStorage(this.uid, {FirebaseFirestore? db})
    : _db = db ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _favorites =>
      _db.collection('users').doc(uid).collection('favorites');

  CollectionReference<Map<String, dynamic>> get _cart =>
      _db.collection('users').doc(uid).collection('cart');

  static String _cartDocId(Map<String, dynamic> entry) =>
      '${entry['productId']}_${entry['size']}';

  @override
  Future<Set<String>> loadFavorites() async {
    final snap = await _favorites.get();
    final ids = {for (final doc in snap.docs) doc.id};
    _favoriteDocs = ids;
    return {...ids};
  }

  @override
  Future<void> saveFavorites(Set<String> ids) async {
    final batch = _db.batch();
    for (final id in ids.difference(_favoriteDocs ?? {})) {
      batch.set(_favorites.doc(id), {'productId': id});
    }
    for (final id in (_favoriteDocs ?? <String>{}).difference(ids)) {
      batch.delete(_favorites.doc(id));
    }
    _favoriteDocs = {...ids};
    await _commit(batch);
  }

  @override
  Future<List<Map<String, dynamic>>> loadCart() async {
    final snap = await _cart.get();
    _cartDocs = {for (final doc in snap.docs) doc.id};
    return [
      for (final doc in snap.docs)
        {
          'productId': doc.data()['productId'],
          'size': doc.data()['size'],
          'quantity': doc.data()['quantity'],
        },
    ];
  }

  @override
  Future<void> saveCart(List<Map<String, dynamic>> entries) async {
    final batch = _db.batch();
    final ids = <String>{};
    for (final entry in entries) {
      final id = _cartDocId(entry);
      ids.add(id);
      batch.set(_cart.doc(id), {
        'productId': entry['productId'],
        'size': entry['size'],
        'quantity': entry['quantity'],
      });
    }
    for (final id in (_cartDocs ?? <String>{}).difference(ids)) {
      batch.delete(_cart.doc(id));
    }
    _cartDocs = ids;
    await _commit(batch);
  }

  /// Medidas do recomendador: `users/{uid}/profile/sizes`.
  DocumentReference<Map<String, dynamic>> get _sizes =>
      _db.collection('users').doc(uid).collection('profile').doc('sizes');

  @override
  Future<Map<String, dynamic>?> loadSizeProfile() async {
    try {
      return (await _sizes.get()).data();
    } catch (e) {
      debugPrint('Não deu para ler as medidas: $e');
      return null;
    }
  }

  @override
  Future<void> saveSizeProfile(Map<String, dynamic> data) async {
    try {
      // Sem merge: um campo apagado no formulário sai também da conta.
      await _sizes.set({...data, 'updatedAt': FieldValue.serverTimestamp()});
    } catch (e) {
      debugPrint('Falhou gravar as medidas: $e');
    }
  }

  /// Sem rede, o Firestore guarda as alterações e envia-as mais tarde;
  /// um erro (ex.: regras) só fica no registo, não deita a app abaixo.
  Future<void> _commit(WriteBatch batch) async {
    try {
      await batch.commit();
    } catch (e) {
      debugPrint('Falhou gravar no Firestore: $e');
    }
  }
}
