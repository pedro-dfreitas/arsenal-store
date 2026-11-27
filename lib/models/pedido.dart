import 'item_carrinho.dart';

/// Um pedido gerado ao finalizar a compra do carrinho.
class Pedido {
  final String id;
  final List<ItemCarrinho> itens;
  final double total;
  final String formaPagamento;
  final String status;
  final DateTime criadoEm;

  const Pedido({
    required this.id,
    required this.itens,
    required this.total,
    required this.formaPagamento,
    required this.status,
    required this.criadoEm,
  });

  int get quantidadeItens => itens.fold<int>(0, (soma, item) => soma + item.quantidade);

  /// Código curto para exibir ao usuário (ex: "#482913").
  String get codigo => id.length > 6 ? id.substring(id.length - 6) : id;

  factory Pedido.fromJson(Map<String, dynamic> json) {
    final dynamic itensJson = json['itens'];
    final dynamic total = json['total'];
    return Pedido(
      id: json['id']?.toString() ?? '',
      itens: itensJson is List
          ? itensJson
              .whereType<Map<String, dynamic>>()
              .map((item) => ItemCarrinho.fromJson(item))
              .toList()
          : <ItemCarrinho>[],
      total: total is num ? total.toDouble() : double.tryParse(total?.toString() ?? '') ?? 0,
      formaPagamento: json['formaPagamento']?.toString() ?? '',
      status: json['status']?.toString() ?? 'Concluído',
      criadoEm: DateTime.tryParse(json['criadoEm']?.toString() ?? '') ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'itens': itens.map((i) => i.toJson()).toList(),
        'total': total,
        'formaPagamento': formaPagamento,
        'status': status,
        'criadoEm': criadoEm.toIso8601String(),
      };
}
