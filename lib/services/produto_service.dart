import 'package:cloud_firestore/cloud_firestore.dart';

class Produto {
  final String? id;
  final String nome;
  final String categoria;
  final String preco;
  final String descricao;

  /// Imagem já processada (redimensionada/comprimida) e codificada em
  /// base64, salva diretamente no documento do Firestore.
  final String imagemBase64;

  /// Suporte a produtos antigos que foram salvos com uma URL de imagem
  /// (campo 'imagem') em vez de base64.
  final String imagemUrlLegado;

  Produto({
    this.id,
    required this.nome,
    required this.categoria,
    required this.preco,
    required this.descricao,
    required this.imagemBase64,
    this.imagemUrlLegado = '',
  });

  Map<String, dynamic> toMap() => {
        'nome': nome,
        'categoria': categoria,
        'preco': preco,
        'descricao': descricao,
        'imagemBase64': imagemBase64,
        'atualizadoEm': FieldValue.serverTimestamp(),
      };

  factory Produto.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return Produto(
      id: doc.id,
      nome: data['nome']?.toString() ?? '',
      categoria: data['categoria']?.toString() ?? '',
      preco: data['preco']?.toString() ?? '',
      descricao: data['descricao']?.toString() ?? '',
      imagemBase64: data['imagemBase64']?.toString() ?? '',
      imagemUrlLegado: data['imagem']?.toString() ?? '',
    );
  }
}

class ProdutoService {
  final _colecao = FirebaseFirestore.instance.collection('produtos');

  /// READ (tempo real) — qualquer mudança no Firestore aparece
  /// automaticamente no app.
  Stream<List<Produto>> streamProdutos() {
    return _colecao.orderBy('nome').snapshots().map(
          (snapshot) => snapshot.docs.map(Produto.fromDoc).toList(),
        );
  }

  /// CREATE
  Future<void> criar(Produto produto) {
    return _colecao.add(produto.toMap());
  }

  /// UPDATE
  Future<void> atualizar(String id, Produto produto) {
    return _colecao.doc(id).update(produto.toMap());
  }

  /// DELETE
  Future<void> excluir(String id) {
    return _colecao.doc(id).delete();
  }
}
