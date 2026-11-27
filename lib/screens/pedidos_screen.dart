import 'package:flutter/material.dart';
import '../models/item_carrinho.dart';
import '../models/pedido.dart';
import '../services/carrinho_controller.dart';
import '../utils/formatters.dart';
import 'carrinho_screen.dart';

class PedidosScreen extends StatefulWidget {
  const PedidosScreen({super.key});

  @override
  State<PedidosScreen> createState() => _PedidosScreenState();
}

class _PedidosScreenState extends State<PedidosScreen> {
  final _carrinho = CarrinhoController.instance;

  late Future<List<Pedido>> _futurePedidos;

  static const _dourado = Color(0xFFC8A951);
  static const _fundoCard = Color(0xFF1E2126);

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  void _carregar() {
    setState(() {
      _futurePedidos = _carrinho.listarPedidos();
    });
  }

  Future<void> _comprarNovamente(Pedido pedido) async {
    final itens = pedido.itens
        .map((i) => i.copyWith(id: ItemCarrinho.gerarId()))
        .toList();
    try {
      await _carrinho.adicionarItens(itens);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Itens adicionados ao carrinho.'),
          action: SnackBarAction(
            label: 'VER',
            textColor: _dourado,
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const CarrinhoScreen()),
              );
            },
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao adicionar: ${mensagemDeErro(e)}')),
        );
      }
    }
  }

  Future<void> _confirmarExclusao(Pedido pedido) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: _fundoCard,
        title: const Text('Remover pedido', style: TextStyle(color: Colors.white)),
        content: Text(
          'Remover o pedido #${pedido.codigo} do seu histórico?',
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
            child: const Text('Remover'),
          ),
        ],
      ),
    );

    if (confirmar != true) return;

    try {
      await _carrinho.excluirPedido(pedido.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Pedido removido do histórico.')),
        );
      }
      _carregar();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao remover: ${mensagemDeErro(e)}')),
        );
      }
    }
  }

  Widget _cardPedido(Pedido pedido) {
    final qtd = pedido.quantidadeItens;

    return Card(
      color: _fundoCard,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ExpansionTile(
        shape: const Border(),
        collapsedShape: const Border(),
        iconColor: _dourado,
        collapsedIconColor: Colors.white54,
        tilePadding: const EdgeInsets.fromLTRB(16, 6, 12, 6),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        leading: const CircleAvatar(
          radius: 22,
          backgroundColor: Color(0xFF3E4A3D),
          child: Icon(Icons.receipt_long_outlined, color: _dourado),
        ),
        title: Row(
          children: [
            Flexible(
              child: Text(
                'Pedido #${pedido.codigo}',
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xFF6B7A5E).withOpacity(0.35),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                pedido.status,
                style: const TextStyle(color: Color(0xFFB9C9A8), fontSize: 10, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text.rich(
            TextSpan(
              style: const TextStyle(color: Colors.white60, fontSize: 12, height: 1.4),
              children: [
                TextSpan(text: '${formatarDataHora(pedido.criadoEm)}\n'),
                TextSpan(text: '$qtd ${qtd == 1 ? 'item' : 'itens'} • ${pedido.formaPagamento} • '),
                TextSpan(
                  text: formatarMoeda(pedido.total),
                  style: const TextStyle(color: _dourado, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
        ),
        children: [
          const Divider(color: Colors.white24, height: 1),
          const SizedBox(height: 10),
          for (final item in pedido.itens)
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
          const SizedBox(height: 10),
          Row(
            children: [
              TextButton.icon(
                onPressed: () => _confirmarExclusao(pedido),
                icon: const Icon(Icons.delete_outline, size: 18),
                label: const Text('Remover'),
                style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
              ),
              const Spacer(),
              FilledButton.icon(
                onPressed: () => _comprarNovamente(pedido),
                icon: const Icon(Icons.replay, size: 18),
                label: const Text('Comprar novamente'),
                style: FilledButton.styleFrom(
                  backgroundColor: _dourado,
                  foregroundColor: Colors.black,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Meus Pedidos')),
      body: RefreshIndicator(
        color: _dourado,
        onRefresh: () async => _carregar(),
        child: FutureBuilder<List<Pedido>>(
          future: _futurePedidos,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator(color: _dourado));
            }

            if (snapshot.hasError) {
              return ListView(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      children: [
                        const Icon(Icons.wifi_off, color: Colors.white38, size: 40),
                        const SizedBox(height: 12),
                        Text(
                          'Erro ao carregar pedidos:\n${mensagemDeErro(snapshot.error!)}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.white70),
                        ),
                        const SizedBox(height: 16),
                        OutlinedButton(
                          onPressed: _carregar,
                          child: const Text('Tentar novamente'),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            }

            final pedidos = snapshot.data ?? [];

            if (pedidos.isEmpty) {
              return ListView(
                children: const [
                  Padding(
                    padding: EdgeInsets.all(40),
                    child: Column(
                      children: [
                        Icon(Icons.shopping_bag_outlined, color: Colors.white38, size: 40),
                        SizedBox(height: 12),
                        Text(
                          'Você ainda não fez nenhum pedido.\nFinalize uma compra no carrinho para vê-la aqui.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.white54),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: pedidos.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) => _cardPedido(pedidos[index]),
            );
          },
        ),
      ),
    );
  }
}
