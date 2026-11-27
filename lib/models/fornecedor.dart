class Fornecedor {
  /// No JSONBin não existe id automático por item (o bin inteiro é um
  /// só JSON), então o próprio app gera esse id na hora de criar
  /// (timestamp único) e salva ele dentro do objeto.
  final String? id;
  final String nome;
  final String telefone;
  final String cidade;
  final String categoria;

  /// Foto do fornecedor, já redimensionada/comprimida e codificada em
  /// base64 (texto), para caber dentro do próprio JSON do bin.
  final String imagemBase64;

  Fornecedor({
    this.id,
    required this.nome,
    required this.telefone,
    required this.cidade,
    required this.categoria,
    this.imagemBase64 = '',
  });

  factory Fornecedor.fromJson(Map<String, dynamic> json) {
    return Fornecedor(
      id: json['id']?.toString(),
      nome: json['nome']?.toString() ?? '',
      telefone: json['telefone']?.toString() ?? '',
      cidade: json['cidade']?.toString() ?? '',
      categoria: json['categoria']?.toString() ?? '',
      imagemBase64: json['imagemBase64']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'nome': nome,
        'telefone': telefone,
        'cidade': cidade,
        'categoria': categoria,
        'imagemBase64': imagemBase64,
      };

  Fornecedor copyWith({String? id}) {
    return Fornecedor(
      id: id ?? this.id,
      nome: nome,
      telefone: telefone,
      cidade: cidade,
      categoria: categoria,
      imagemBase64: imagemBase64,
    );
  }
}
