/// Um item dentro do carrinho de compras.
///
/// Guarda uma "foto" do produto no momento em que ele foi adicionado
/// (nome, categoria e preço), mas SEM a imagem: a imagem continua no
/// Firestore e é buscada pelo [produtoId] na hora de exibir. Isso
/// mantém o JSON do JSONBin pequeno.
class ItemCarrinho {
  final String id;
  final String produtoId;
  final String nome;
  final String categoria;

  /// Preço como foi cadastrado (ex: "R$ 2.450,00").
  final String precoTexto;

  /// Preço convertido para número, usado nos cálculos.
  final double precoUnitario;

  final int quantidade;
  final DateTime adicionadoEm;

  const ItemCarrinho({
    required this.id,
    required this.produtoId,
    required this.nome,
    required this.categoria,
    required this.precoTexto,
    required this.precoUnitario,
    required this.quantidade,
    required this.adicionadoEm,
  });

  double get subtotal => precoUnitario * quantidade;

  static int _contador = 0;

  /// Gera um id único no próprio app (o JSONBin não gera ids por item).
  static String gerarId() {
    _contador++;
    return '${DateTime.now().microsecondsSinceEpoch}$_contador';
  }

  static double _lerDouble(dynamic valor) {
    if (valor is num) return valor.toDouble();
    return double.tryParse(valor?.toString() ?? '') ?? 0;
  }

  static int _lerInt(dynamic valor, int padrao) {
    if (valor is num) return valor.toInt();
    return int.tryParse(valor?.toString() ?? '') ?? padrao;
  }

  factory ItemCarrinho.fromJson(Map<String, dynamic> json) {
    return ItemCarrinho(
      id: json['id']?.toString() ?? gerarId(),
      produtoId: json['produtoId']?.toString() ?? '',
      nome: json['nome']?.toString() ?? '',
      categoria: json['categoria']?.toString() ?? '',
      precoTexto: json['precoTexto']?.toString() ?? '',
      precoUnitario: _lerDouble(json['precoUnitario']),
      quantidade: _lerInt(json['quantidade'], 1),
      adicionadoEm: DateTime.tryParse(json['adicionadoEm']?.toString() ?? '') ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'produtoId': produtoId,
        'nome': nome,
        'categoria': categoria,
        'precoTexto': precoTexto,
        'precoUnitario': precoUnitario,
        'quantidade': quantidade,
        'adicionadoEm': adicionadoEm.toIso8601String(),
      };

  ItemCarrinho copyWith({String? id, int? quantidade}) {
    return ItemCarrinho(
      id: id ?? this.id,
      produtoId: produtoId,
      nome: nome,
      categoria: categoria,
      precoTexto: precoTexto,
      precoUnitario: precoUnitario,
      quantidade: quantidade ?? this.quantidade,
      adicionadoEm: adicionadoEm,
    );
  }
}
