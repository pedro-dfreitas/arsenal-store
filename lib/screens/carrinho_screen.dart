import 'dart:convert';
import 'package:flutter/material.dart';
import '../models/item_carrinho.dart';
import '../services/carrinho_controller.dart';
import '../services/notificacao_service.dart';
import '../services/produto_service.dart';
import '../utils/formatters.dart';
import '../widgets/seletor_quantidade.dart';

class CarrinhoScreen extends StatefulWidget {
  const CarrinhoScreen({super.key});

  @override
  State<CarrinhoScreen> createState() => _CarrinhoScreenState();
}

class _CarrinhoScreenState extends State<CarrinhoScreen> {
  final _carrinho = CarrinhoController.instance;
  final _produtoService = ProdutoService();

  /// Os produtos do Firestore são usados só para mostrar a foto de
  /// cada item (a foto não é salva no JSONBin para economizar espaço).
  late final Stream<List<Produto>> _produtosStream;

  static const _dourado = Color(0xFFC8A951);
  static const _fundoCard = Color(0xFF1E2126);

  static const _formasPagamento = <String, IconData>{
    'Pix': Icons.pix,
    'Cartão de crédito': Icons.credit_card,
    'Boleto': Icons.receipt_long_outlined,
  };

  @override
  void initState() {
    super.initState();
    _produtosStream = _produtoService.streamProdutos();
    // Sempre busca a versão mais recente do carrinho ao abrir a tela.
    WidgetsBinding.instance.addPostFrameCallback((_) => _carrinho.carregar(forcar: true));
  }

  void _mostrarErro(String prefixo, Object erro) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$prefixo: ${mensagemDeErro(erro)}')),
    );
  }

  Future<void> _alterarQuantidade(ItemCarrinho item, int quantidade) async {
    if (quantidade < 1) {
      await _remover(item);
      return;
    }
    try {
      await _carrinho.atualizarQuantidade(item.id, quantidade);
    } catch (e) {
      _mostrarErro('Erro ao atualizar quantidade', e);
    }
  }

  Future<void> _remover(ItemCarrinho item) async {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text('${item.nome} removido do carrinho.'),
        action: SnackBarAction(
          label: 'DESFAZER',
          textColor: _dourado,
          onPressed: () async {
            try {
              await _carrinho.adicionarItens([item]);
            } catch (e) {
              _mostrarErro('Erro ao restaurar item', e);
            }
          },
        ),
      ),
    );
    try {
      await _carrinho.remover(item.id);
    } catch (e) {
      _mostrarErro('Erro ao remover', e);
    }
  }

  Future<void> _confirmarLimpeza() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: _fundoCard,
        title: const Text('Esvaziar carrinho', style: TextStyle(color: Colors.white)),
        content: const Text(
          'Tem certeza que deseja remover todos os itens do carrinho?',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
            child: const Text('Esvaziar'),
          ),
        ],
      ),
    );

    if (confirmar != true) return;

    try {
      await _carrinho.limpar();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Carrinho esvaziado.')),
        );
      }
    } catch (e) {
      _mostrarErro('Erro ao esvaziar', e);
    }
  }

  /// Abre o resumo do pedido para escolher a forma de pagamento.
  /// Devolve a forma escolhida, ou null se o usuário cancelar.
  Future<String?> _escolherPagamento() {
    var formaSelecionada = _formasPagamento.keys.first;

    return showModalBottomSheet<String>(
      context: context,
      backgroundColor: const Color(0xFF1A1D22),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) => SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Confirmar pedido',
                  style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: _fundoCard,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      for (final item in _carrinho.itens)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 3),
                          child: Row(
                            children: [
                              Text('${item.quantidade}x ', style: const TextStyle(color: _dourado, fontWeight: FontWeight.bold)),
                              Expanded(
                                child: Text(
                                  item.nome,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(color: Colors.white70),
                                ),
                              ),
                              Text(formatarMoeda(item.subtotal), style: const TextStyle(color: Colors.white70)),
                            ],
                          ),
                        ),
                      const Divider(color: Colors.white24, height: 20),
                      Row(
                        children: [
                          const Expanded(
                            child: Text('Total', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                          ),
                          Text(
                            formatarMoeda(_carrinho.total),
                            style: const TextStyle(color: _dourado, fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'Forma de pagamento',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final forma in _formasPagamento.entries)
                      ChoiceChip(
                        avatar: Icon(
                          forma.value,
                          size: 18,
                          color: formaSelecionada == forma.key ? Colors.black : Colors.white70,
                        ),
                        label: Text(forma.key),
                        selected: formaSelecionada == forma.key,
                        showCheckmark: false,
                        onSelected: (_) => setSheetState(() => formaSelecionada = forma.key),
                        backgroundColor: _fundoCard,
                        selectedColor: _dourado,
                        labelStyle: TextStyle(
                          color: formaSelecionada == forma.key ? Colors.black : Colors.white70,
                          fontWeight: formaSelecionada == forma.key ? FontWeight.bold : FontWeight.normal,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                          side: BorderSide.none,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: () => Navigator.pop(context, formaSelecionada),
                  icon: const Icon(Icons.lock_outline),
                  label: const Text('Confirmar compra'),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.all(16),
                    backgroundColor: _dourado,
                    foregroundColor: Colors.black,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _finalizarCompra() async {
    final formaPagamento = await _escolherPagamento();
    if (formaPagamento == null || !mounted) return;

    try {
      final pedido = await _carrinho.finalizarCompra(formaPagamento);
      if (!mounted) return;

      Navigator.of(context).maybePop();

      final qtd = pedido.quantidadeItens;
      NotificacaoService.mostrar(
        titulo: 'Compra concluída!',
        mensagem: 'Pedido #${pedido.codigo} • $qtd ${qtd == 1 ? 'item' : 'itens'} • '
            '${formatarMoeda(pedido.total)} no $formaPagamento. Toque para ver seus pedidos.',
        icone: Icons.check_circle_outline,
        aoTocar: () => NotificacaoService.navigatorKey.currentState?.pushNamed('/pedidos'),
      );
    } catch (e) {
      _mostrarErro('Não foi possível finalizar a compra', e);
    }
  }

  Widget _thumbnail(Produto? produto) {
    Widget conteudo;
    if (produto != null && produto.imagemBase64.isNotEmpty) {
      conteudo = Image.memory(base64Decode(produto.imagemBase64), fit: BoxFit.contain);
    } else if (produto != null && produto.imagemUrlLegado.isNotEmpty) {
      conteudo = Image.network(produto.imagemUrlLegado, fit: BoxFit.contain);
    } else {
      conteudo = const Icon(Icons.image_not_supported_outlined, color: Colors.black26);
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: 72,
        height: 72,
        color: const Color(0xFFF4F1E8),
        padding: const EdgeInsets.all(6),
        child: conteudo,
      ),
    );
  }

  Widget _cardItem(ItemCarrinho item, Produto? produto) {
    return Dismissible(
      key: ValueKey(item.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        decoration: BoxDecoration(
          color: Colors.redAccent.withOpacity(0.15),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(Icons.delete_outline, color: Colors.redAccent),
      ),
      onDismissed: (_) => _remover(item),
      child: Card(
        color: _fundoCard,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _thumbnail(produto),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            item.nome,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                          ),
                        ),
                        InkWell(
                          borderRadius: BorderRadius.circular(20),
                          onTap: () => _remover(item),
                          child: const Padding(
                            padding: EdgeInsets.all(4),
                            child: Icon(Icons.close, size: 18, color: Colors.white38),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${item.categoria} • ${formatarMoeda(item.precoUnitario)} un.',
                      style: const TextStyle(color: Colors.white60, fontSize: 12),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        SeletorQuantidade(
                          quantidade: item.quantidade,
                          permitirRemover: true,
                          compacto: true,
                          aoAlterar: (nova) => _alterarQuantidade(item, nova),
                        ),
                        const Spacer(),
                        Text(
                          formatarMoeda(item.subtotal),
                          style: const TextStyle(color: _dourado, fontWeight: FontWeight.bold, fontSize: 15),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _resumo() {
    final qtd = _carrinho.quantidadeTotal;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1D22),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.4), blurRadius: 16, offset: const Offset(0, -4)),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '$qtd ${qtd == 1 ? 'item' : 'itens'}',
                    style: const TextStyle(color: Colors.white60),
                  ),
                ),
                Text(formatarMoeda(_carrinho.total), style: const TextStyle(color: Colors.white70)),
              ],
            ),
            const Divider(color: Colors.white24, height: 20),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Total',
                    style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
                Text(
                  formatarMoeda(_carrinho.total),
                  style: const TextStyle(color: _dourado, fontSize: 22, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: (_carrinho.finalizando || _carrinho.sincronizando) ? null : _finalizarCompra,
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.all(16),
                  backgroundColor: _dourado,
                  foregroundColor: Colors.black,
                  disabledBackgroundColor: _dourado.withOpacity(0.4),
                ),
                icon: _carrinho.finalizando
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black),
                      )
                    : const Icon(Icons.shopping_bag_outlined),
                label: Text(_carrinho.finalizando ? 'Processando...' : 'Finalizar compra'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _estadoVazio() {
    return ListView(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(32, 80, 32, 32),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: _fundoCard,
                  shape: BoxShape.circle,
                  border: Border.all(color: _dourado.withOpacity(0.3)),
                ),
                child: const Icon(Icons.shopping_cart_outlined, color: _dourado, size: 44),
              ),
              const SizedBox(height: 18),
              const Text(
                'Seu carrinho está vazio',
                style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              const Text(
                'Adicione produtos do catálogo para continuar.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white54),
              ),
              const SizedBox(height: 22),
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.storefront_outlined, color: _dourado),
                label: const Text('Ver catálogo', style: TextStyle(color: _dourado)),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: _dourado),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _estadoErro(String erro) {
    return ListView(
      children: [
        Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            children: [
              const Icon(Icons.wifi_off, color: Colors.white38, size: 40),
              const SizedBox(height: 12),
              Text(
                'Erro ao carregar o carrinho:\n$erro',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: () => _carrinho.carregar(forcar: true),
                child: const Text('Tentar novamente'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _carrinho,
      builder: (context, _) {
        final itens = _carrinho.itens;

        Widget corpo;
        if (_carrinho.carregando && itens.isEmpty) {
          corpo = const Center(child: CircularProgressIndicator(color: _dourado));
        } else if (_carrinho.erro != null && itens.isEmpty) {
          corpo = _estadoErro(_carrinho.erro!);
        } else if (itens.isEmpty) {
          corpo = _estadoVazio();
        } else {
          corpo = StreamBuilder<List<Produto>>(
            stream: _produtosStream,
            builder: (context, snapshot) {
              final produtosPorId = <String, Produto>{
                for (final p in snapshot.data ?? const <Produto>[])
                  if (p.id != null) p.id!: p,
              };

              return ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: itens.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final item = itens[index];
                  return _cardItem(item, produtosPorId[item.produtoId]);
                },
              );
            },
          );
        }

        return Scaffold(
          appBar: AppBar(
            title: const Text('Meu Carrinho'),
            actions: [
              if (itens.isNotEmpty)
                IconButton(
                  onPressed: _carrinho.finalizando ? null : _confirmarLimpeza,
                  icon: const Icon(Icons.delete_sweep_outlined),
                  tooltip: 'Esvaziar carrinho',
                ),
            ],
            bottom: _carrinho.sincronizando || (_carrinho.carregando && itens.isNotEmpty)
                ? const PreferredSize(
                    preferredSize: Size.fromHeight(2),
                    child: LinearProgressIndicator(minHeight: 2, color: _dourado, backgroundColor: Colors.transparent),
                  )
                : null,
          ),
          body: RefreshIndicator(
            color: _dourado,
            onRefresh: () => _carrinho.carregar(forcar: true),
            child: corpo,
          ),
          bottomNavigationBar: itens.isEmpty ? null : _resumo(),
        );
      },
    );
  }
}
