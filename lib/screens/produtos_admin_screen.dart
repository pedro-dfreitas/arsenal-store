import 'dart:convert';
import 'package:flutter/material.dart';
import '../services/produto_service.dart';
import 'produto_form_screen.dart';

class ProdutosAdminScreen extends StatefulWidget {
  const ProdutosAdminScreen({super.key});

  @override
  State<ProdutosAdminScreen> createState() => _ProdutosAdminScreenState();
}

class _ProdutosAdminScreenState extends State<ProdutosAdminScreen> {
  final _produtoService = ProdutoService();

  static const _dourado = Color(0xFFC8A951);
  static const _fundoCard = Color(0xFF1E2126);

  Future<void> _confirmarExclusao(Produto produto) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: _fundoCard,
        title: const Text('Excluir produto', style: TextStyle(color: Colors.white)),
        content: Text(
          'Tem certeza que deseja excluir "${produto.nome}"? Essa ação não pode ser desfeita.',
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
            child: const Text('Excluir'),
          ),
        ],
      ),
    );

    if (confirmar == true) {
      await _produtoService.excluir(produto.id!);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Produto excluído.')),
        );
      }
    }
  }

  Widget _thumbnail(Produto produto) {
    if (produto.imagemBase64.isNotEmpty) {
      return Image.memory(base64Decode(produto.imagemBase64), fit: BoxFit.cover);
    }
    if (produto.imagemUrlLegado.isNotEmpty) {
      return Image.network(produto.imagemUrlLegado, fit: BoxFit.cover);
    }
    return const Icon(Icons.image_not_supported_outlined, color: Colors.white24);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Gerenciar Produtos')),
      body: StreamBuilder<List<Produto>>(
        stream: _produtoService.streamProdutos(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Erro ao carregar: ${snapshot.error}',
                style: const TextStyle(color: Colors.white70),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator(color: _dourado));
          }

          final produtos = snapshot.data!;
          if (produtos.isEmpty) {
            return const Center(
              child: Text(
                'Nenhum produto cadastrado ainda.\nToque no + para adicionar.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white54),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: produtos.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final produto = produtos[index];
              return Card(
                color: _fundoCard,
                margin: EdgeInsets.zero,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(10),
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: SizedBox(
                      width: 56,
                      height: 56,
                      child: Container(
                        color: const Color(0xFFF4F1E8),
                        child: _thumbnail(produto),
                      ),
                    ),
                  ),
                  title: Text(produto.nome, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(
                    '${produto.categoria} • ${produto.preco}',
                    style: const TextStyle(color: Colors.white70),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit_outlined, color: _dourado),
                        tooltip: 'Editar',
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => ProdutoFormScreen(produto: produto)),
                          );
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                        tooltip: 'Excluir',
                        onPressed: () => _confirmarExclusao(produto),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: _dourado,
        foregroundColor: Colors.black,
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const ProdutoFormScreen()),
          );
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}
