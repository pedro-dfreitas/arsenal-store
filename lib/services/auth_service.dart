import 'package:firebase_auth/firebase_auth.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  Future<UserCredential> signIn({
    required String email,
    required String senha,
  }) {
    return _auth.signInWithEmailAndPassword(email: email, password: senha);
  }

  Future<UserCredential> signUp({
    required String email,
    required String senha,
  }) {
    return _auth.createUserWithEmailAndPassword(email: email, password: senha);
  }

  Future<void> signOut() {
    return _auth.signOut();
  }

  Future<void> reautenticar(String email, String senha) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw FirebaseAuthException(code: 'no-current-user');
    }
    final credential = EmailAuthProvider.credential(email: email, password: senha);
    await user.reauthenticateWithCredential(credential);
  }

  Future<void> excluirConta() async {
    final user = _auth.currentUser;
    if (user != null) {
      await user.delete();
    }
  }

  String traduzErro(String code) {
    switch (code) {
      case 'user-not-found':
        return 'Usuário não encontrado';
      case 'wrong-password':
        return 'Senha incorreta';
      case 'invalid-credential':
        return 'E-mail ou senha inválidos';
      case 'email-already-in-use':
        return 'Este e-mail já está cadastrado';
      case 'invalid-email':
        return 'E-mail inválido';
      case 'weak-password':
        return 'Senha muito fraca (mínimo 6 caracteres)';
      case 'network-request-failed':
        return 'Falha de conexão. Verifique sua internet';
      case 'too-many-requests':
        return 'Muitas tentativas. Tente novamente mais tarde';
      case 'requires-recent-login':
        return 'Por segurança, faça login novamente antes de continuar';
      default:
        return 'Erro ao autenticar ($code)';
    }
  }
}
