import 'package:cloud_firestore/cloud_firestore.dart';

class UsuarioService {
  final _db = FirebaseFirestore.instance;

  Future<void> salvarUsuario({
    required String uid,
    required String nome,
    required String telefone,
    required String email,
  }) {
    return _db.collection('usuarios').doc(uid).set({
      'nome': nome,
      'telefone': telefone,
      'email': email,
      'criadoEm': FieldValue.serverTimestamp(),
    });
  }

  Future<Map<String, dynamic>?> buscarUsuario(String uid) async {
    final doc = await _db.collection('usuarios').doc(uid).get();
    return doc.data();
  }

  Future<void> atualizarUsuario({
    required String uid,
    required String nome,
    required String telefone,
  }) {
    return _db.collection('usuarios').doc(uid).update({
      'nome': nome,
      'telefone': telefone,
    });
  }

  Future<void> excluirUsuario(String uid) {
    return _db.collection('usuarios').doc(uid).delete();
  }
}
