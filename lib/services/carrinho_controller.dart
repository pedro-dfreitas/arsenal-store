import 'package:flutter/foundation.dart';
import '../models/item_carrinho.dart';
import '../models/pedido.dart';
import '../utils/formatters.dart';
import 'auth_service.dart';
import 'carrinho_api_service.dart';
import 'produto_service.dart';

/// Estado do carrinho compartilhado pelo app inteiro (o selo no ícone
/// do carrinho, o botão flutuante da loja e a tela do carrinho leem
/// daqui).
///
/// As alterações são "otimistas": a tela muda na hora e a gravação no
/// JSONBin acontece em seguida. Se o servidor falhar, o carrinho é
/// recarregado do JSONBin para voltar ao estado real e o erro é
/// repassado para a tela mostrar a mensagem.
class CarrinhoController extends ChangeNotifier {
  CarrinhoController._();

  static final CarrinhoController instance = CarrinhoController._();

  final CarrinhoApiService _api = CarrinhoApiService();
  final AuthService _auth = AuthService();

  List<ItemCarrinho> _itens = [];
  bool _carregando = false;
  bool _finalizando = false;
  String? _erro;
  String? _uidCarregado;
  int _operacoesPendentes = 0;

  List<ItemCarrinho> get itens => List.unmodifiable(_itens);
  bool get carregando => _carregando;
  bool get finalizando => _finalizando;
  bool get sincronizando => _operacoesPendentes > 0;
  String? get erro => _erro;
  bool get vazio => _itens.isEmpty;

  int get quantidadeTotal => _itens.fold<int>(0, (soma, item) => soma + item.quantidade);
  double get total => _itens.fold<double>(0, (soma, item) => soma + item.subtotal);

  String get _uid => _auth.currentUser?.uid ?? 'anonimo';

  int quantidadeDoProduto(String produtoId) {
    for (final item in _itens) {
      if (item.produtoId == produtoId) return item.quantidade;
    }
    return 0;
  }

  /// READ — busca o carrinho no JSONBin. Sem [forcar], só busca se
  /// ainda não carregou para o usuário logado.
  Future<void> carregar({bool forcar = false}) async {
    final uid = _uid;
    if (!forcar && _uidCarregado == uid) return;

    _carregando = true;
    _erro = null;
    notifyListeners();

    try {
      final lidos = await _api.listarItens(uid);
      // Se o usuário mexeu no carrinho enquanto carregava, a versão
      // local é mais nova: não sobrescreve.
      if (_operacoesPendentes == 0) _itens = lidos;
      _uidCarregado = uid;
    } catch (e) {
      _erro = mensagemDeErro(e);
    } finally {
      _carregando = false;
      notifyListeners();
    }
  }

  /// Aplica a alteração na tela na hora e grava no JSONBin.
  Future<void> _sincronizar(
    List<ItemCarrinho> Function(List<ItemCarrinho> itens) alteracaoLocal,
    Future<List<ItemCarrinho>> Function(String uid) chamadaApi,
  ) async {
    final uid = _uid;
    _itens = alteracaoLocal(_itens);
    _erro = null;
    _operacoesPendentes++;
    notifyListeners();

    try {
      final doServidor = await chamadaApi(uid);
      _operacoesPendentes--;
      // Só aceita a versão do servidor quando não há outra gravação
      // na fila (senão a tela "piscaria" para um estado antigo).
      if (_operacoesPendentes == 0) _itens = doServidor;
      notifyListeners();
    } catch (e) {
      _operacoesPendentes--;
      notifyListeners();
      if (_operacoesPendentes == 0) await carregar(forcar: true);
      rethrow;
    }
  }

  ItemCarrinho _itemDoProduto(Produto produto, int quantidade) {
    return ItemCarrinho(
      id: ItemCarrinho.gerarId(),
      produtoId: produto.id ?? produto.nome,
      nome: produto.nome,
      categoria: produto.categoria,
      precoTexto: produto.preco,
      precoUnitario: converterPreco(produto.preco),
      quantidade: quantidade,
      adicionadoEm: DateTime.now(),
    );
  }

  /// CREATE — adiciona um produto do catálogo ao carrinho.
  Future<void> adicionarProduto(Produto produto, {int quantidade = 1}) {
    final novo = _itemDoProduto(produto, quantidade);
    return adicionarItens([novo]);
  }

  /// CREATE — adiciona itens prontos (usado no "Desfazer" e no
  /// "Comprar novamente").
  Future<void> adicionarItens(List<ItemCarrinho> novos) {
    return _sincronizar(
      (itens) => CarrinhoApiService.aplicarAdicao(itens, novos),
      (uid) => _api.adicionarItens(uid, novos),
    );
  }

  /// UPDATE — altera a quantidade (menor que 1 remove o item).
  Future<void> atualizarQuantidade(String itemId, int quantidade) {
    return _sincronizar(
      (itens) => CarrinhoApiService.aplicarQuantidade(itens, itemId, quantidade),
      (uid) => _api.atualizarQuantidade(uid, itemId, quantidade),
    );
  }

  /// DELETE — remove um item.
  Future<void> remover(String itemId) {
    return _sincronizar(
      (itens) => CarrinhoApiService.aplicarRemocao(itens, itemId),
      (uid) => _api.removerItem(uid, itemId),
    );
  }

  /// DELETE — esvazia o carrinho.
  Future<void> limpar() {
    return _sincronizar(
      (_) => <ItemCarrinho>[],
      (uid) => _api.limpar(uid),
    );
  }

  /// Finaliza a compra: gera o pedido no JSONBin e esvazia o carrinho.
  Future<Pedido> finalizarCompra(String formaPagamento) async {
    if (_finalizando) throw Exception('A compra já está sendo processada.');
    if (_itens.isEmpty) throw Exception('Seu carrinho está vazio.');

    _finalizando = true;
    _erro = null;
    notifyListeners();

    try {
      final pedido = await _api.finalizarCompra(_uid, formaPagamento: formaPagamento);
      _itens = [];
      return pedido;
    } finally {
      _finalizando = false;
      notifyListeners();
    }
  }

  Future<List<Pedido>> listarPedidos() => _api.listarPedidos(_uid);

  Future<void> excluirPedido(String pedidoId) => _api.excluirPedido(_uid, pedidoId);

  /// Limpa o estado local (chamado no logout, para o próximo usuário
  /// não ver o carrinho do anterior).
  void resetar() {
    _itens = [];
    _uidCarregado = null;
    _erro = null;
    notifyListeners();
  }
}
