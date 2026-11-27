import '../models/item_carrinho.dart';
import '../models/pedido.dart';
import 'jsonbin_client.dart';

/// CRUD do carrinho de compras e dos pedidos no JSONBin.io.
///
/// Cada usuário (uid do Firebase Auth) tem o seu carrinho e o seu
/// histórico de pedidos dentro do bin:
///
/// {
///   "carrinhos": { "<uid>": [ ItemCarrinho, ... ] },
///   "pedidos":   { "<uid>": [ Pedido, ... ] }
/// }
///
/// Todas as operações de escrita devolvem o carrinho atualizado, como
/// ficou salvo no servidor.
class CarrinhoApiService {
  final JsonBinClient _bin = JsonBinClient.doBin(JsonBinConfig.binCarrinho);

  static const String _chaveCarrinhos = 'carrinhos';
  static const String _chavePedidos = 'pedidos';

  static const int quantidadeMaxima = 99;

  /// Mantém a quantidade entre 1 e [quantidadeMaxima].
  static int limitarQuantidade(int quantidade) {
    if (quantidade < 1) return 1;
    if (quantidade > quantidadeMaxima) return quantidadeMaxima;
    return quantidade;
  }

  /// Limite de pedidos guardados por usuário, para o bin não estourar
  /// o tamanho do plano gratuito.
  static const int _limitePedidos = 50;

  // ---------------------------------------------------------------
  // Regras do carrinho (usadas aqui e no app, para a tela atualizar
  // na hora, antes da resposta do servidor).
  // ---------------------------------------------------------------

  /// Adiciona [novos] à lista. Se o produto já estiver no carrinho,
  /// soma a quantidade em vez de criar uma linha repetida.
  static List<ItemCarrinho> aplicarAdicao(List<ItemCarrinho> itens, List<ItemCarrinho> novos) {
    final resultado = [...itens];
    for (final novo in novos) {
      final index = resultado.indexWhere((i) => i.produtoId == novo.produtoId);
      if (index == -1) {
        resultado.add(novo.copyWith(quantidade: limitarQuantidade(novo.quantidade)));
      } else {
        final atual = resultado[index];
        resultado[index] = atual.copyWith(
          quantidade: limitarQuantidade(atual.quantidade + novo.quantidade),
        );
      }
    }
    return resultado;
  }

  /// Altera a quantidade de um item; quantidade menor que 1 remove o item.
  static List<ItemCarrinho> aplicarQuantidade(List<ItemCarrinho> itens, String itemId, int quantidade) {
    if (quantidade < 1) return aplicarRemocao(itens, itemId);
    return itens
        .map((i) => i.id == itemId ? i.copyWith(quantidade: limitarQuantidade(quantidade)) : i)
        .toList();
  }

  static List<ItemCarrinho> aplicarRemocao(List<ItemCarrinho> itens, String itemId) {
    return itens.where((i) => i.id != itemId).toList();
  }

  // ---------------------------------------------------------------
  // Leitura e gravação dentro do JSON do bin
  // ---------------------------------------------------------------

  Map<String, dynamic> _secao(Map<String, dynamic> raiz, String chave) {
    final dynamic atual = raiz[chave];
    if (atual is Map<String, dynamic>) return atual;
    final nova = <String, dynamic>{};
    raiz[chave] = nova;
    return nova;
  }

  List<ItemCarrinho> _lerItens(Map<String, dynamic> raiz, String uid) {
    final dynamic lista = _secao(raiz, _chaveCarrinhos)[uid];
    if (lista is! List) return [];
    return lista
        .whereType<Map<String, dynamic>>()
        .map((item) => ItemCarrinho.fromJson(item))
        .toList();
  }

  void _gravarItens(Map<String, dynamic> raiz, String uid, List<ItemCarrinho> itens) {
    _secao(raiz, _chaveCarrinhos)[uid] = itens.map((i) => i.toJson()).toList();
  }

  List<Pedido> _lerPedidos(Map<String, dynamic> raiz, String uid) {
    final dynamic lista = _secao(raiz, _chavePedidos)[uid];
    if (lista is! List) return [];
    return lista
        .whereType<Map<String, dynamic>>()
        .map((item) => Pedido.fromJson(item))
        .toList();
  }

  void _gravarPedidos(Map<String, dynamic> raiz, String uid, List<Pedido> pedidos) {
    _secao(raiz, _chavePedidos)[uid] = pedidos.map((p) => p.toJson()).toList();
  }

  /// Aplica [alteracao] no carrinho do usuário e salva.
  Future<List<ItemCarrinho>> _alterarCarrinho(
    String uid,
    List<ItemCarrinho> Function(List<ItemCarrinho> itens) alteracao,
  ) {
    return _bin.alterar((raiz) {
      final itens = alteracao(_lerItens(raiz, uid));
      _gravarItens(raiz, uid, itens);
      return itens;
    });
  }

  // ---------------------------------------------------------------
  // CRUD do carrinho
  // ---------------------------------------------------------------

  /// READ — itens do carrinho do usuário.
  Future<List<ItemCarrinho>> listarItens(String uid) {
    return _bin.ler((raiz) => _lerItens(raiz, uid));
  }

  /// CREATE — adiciona itens (ou soma a quantidade, se já existirem).
  Future<List<ItemCarrinho>> adicionarItens(String uid, List<ItemCarrinho> novos) {
    return _alterarCarrinho(uid, (itens) => aplicarAdicao(itens, novos));
  }

  /// UPDATE — altera a quantidade de um item.
  Future<List<ItemCarrinho>> atualizarQuantidade(String uid, String itemId, int quantidade) {
    return _alterarCarrinho(uid, (itens) => aplicarQuantidade(itens, itemId, quantidade));
  }

  /// DELETE — remove um item do carrinho.
  Future<List<ItemCarrinho>> removerItem(String uid, String itemId) {
    return _alterarCarrinho(uid, (itens) => aplicarRemocao(itens, itemId));
  }

  /// DELETE — esvazia o carrinho inteiro.
  Future<List<ItemCarrinho>> limpar(String uid) {
    return _alterarCarrinho(uid, (_) => <ItemCarrinho>[]);
  }

  // ---------------------------------------------------------------
  // Finalização e pedidos
  // ---------------------------------------------------------------

  /// Transforma o carrinho em um pedido e esvazia o carrinho, numa
  /// única gravação (ou acontece tudo, ou nada).
  Future<Pedido> finalizarCompra(String uid, {required String formaPagamento}) {
    return _bin.alterar((raiz) {
      final itens = _lerItens(raiz, uid);
      if (itens.isEmpty) {
        throw Exception('Seu carrinho está vazio.');
      }

      final pedido = Pedido(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        itens: itens,
        total: itens.fold<double>(0, (soma, item) => soma + item.subtotal),
        formaPagamento: formaPagamento,
        status: 'Concluído',
        criadoEm: DateTime.now(),
      );

      final pedidos = [pedido, ..._lerPedidos(raiz, uid)];
      _gravarPedidos(raiz, uid, pedidos.take(_limitePedidos).toList());
      _gravarItens(raiz, uid, <ItemCarrinho>[]);

      return pedido;
    });
  }

  /// READ — histórico de pedidos do usuário (mais recente primeiro).
  Future<List<Pedido>> listarPedidos(String uid) {
    return _bin.ler((raiz) => _lerPedidos(raiz, uid));
  }

  /// DELETE — remove um pedido do histórico.
  Future<void> excluirPedido(String uid, String pedidoId) {
    return _bin.alterar<void>((raiz) {
      final pedidos = _lerPedidos(raiz, uid)..removeWhere((p) => p.id == pedidoId);
      _gravarPedidos(raiz, uid, pedidos);
    });
  }
}
