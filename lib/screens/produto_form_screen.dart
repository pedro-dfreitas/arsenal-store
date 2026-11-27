import 'dart:convert';
import 'package:flutter/material.dart';
import '../services/imagem_service.dart';
import '../services/produto_service.dart';

class ProdutoFormScreen extends StatefulWidget {
  const ProdutoFormScreen({super.key, this.produto});

  /// Se vier preenchido, a tela abre em modo EDIÇÃO desse produto.
  /// Se vier nulo, a tela abre em modo CRIAÇÃO de um novo produto.
  final Produto? produto;

  @override
  State<ProdutoFormScreen> createState() => _ProdutoFormScreenState();
}

class _ProdutoFormScreenState extends State<ProdutoFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _produtoService = ProdutoService();
  final _imagemService = ImagemService();

  late final TextEditingController _nomeController;
  late final TextEditingController _categoriaController;
  late final TextEditingController _precoController;
  late final TextEditingController _descricaoController;

  String? _imagemBase64;
  bool _processandoImagem = false;
  bool _salvando = false;

  static const _dourado = Color(0xFFC8A951);
  static const _fundoCard = Color(0xFF1E2126);

  bool get _editando => widget.produto != null;

  @override
  void initState() {
    super.initState();
    final p = widget.produto;
    _nomeController = TextEditingController(text: p?.nome ?? '');
    _categoriaController = TextEditingController(text: p?.categoria ?? '');
    _precoController = TextEditingController(text: p?.preco ?? '');
    _descricaoController = TextEditingController(text: p?.descricao ?? '');
    _imagemBase64 = p?.imagemBase64.isNotEmpty == true ? p!.imagemBase64 : null;
  }

  @override
  void dispose() {
    _nomeController.dispose();
    _categoriaController.dispose();
    _precoController.dispose();
    _descricaoController.dispose();
    super.dispose();
  }

  Future<void> _escolherImagem() async {
    setState(() => _processandoImagem = true);
    try {
      final resultado = await _imagemService.selecionarEProcessarImagem();
      if (resultado != null) {
        setState(() => _imagemBase64 = resultado);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao processar imagem: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _processandoImagem = false);
    }
  }

  Future<void> _salvar() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _salvando = true);
    try {
      final produto = Produto(
        nome: _nomeController.text.trim(),
        categoria: _categoriaController.text.trim(),
        preco: _precoController.text.trim(),
        descricao: _descricaoController.text.trim(),
        imagemBase64: _imagemBase64 ?? '',
      );

      if (_editando) {
        await _produtoService.atualizar(widget.produto!.id!, produto);
      } else {
        await _produtoService.criar(produto);
      }

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_editando ? 'Produto atualizado!' : 'Produto criado!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao salvar: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_editando ? 'Editar Produto' : 'Novo Produto')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Seletor / prévia da imagem
                GestureDetector(
                  onTap: _processandoImagem ? null : _escolherImagem,
                  child: Container(
                    height: 180,
                    decoration: BoxDecoration(
                      color: _fundoCard,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.white24),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: _processandoImagem
                        ? const Center(child: CircularProgressIndicator(color: _dourado))
                        : _imagemBase64 != null
                            ? Stack(
                                fit: StackFit.expand,
                                children: [
                                  Container(
                                    color: const Color(0xFFF4F1E8),
                                    padding: const EdgeInsets.all(12),
                                    child: Image.memory(
                                      base64Decode(_imagemBase64!),
                                      fit: BoxFit.contain,
                                    ),
                                  ),
                                  Positioned(
                                    right: 8,
                                    bottom: 8,
                                    child: Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: const BoxDecoration(
                                        color: _dourado,
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(Icons.edit, size: 18, color: Colors.black),
                                    ),
                                  ),
                                ],
                              )
                            : const Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.add_photo_alternate_outlined, color: Colors.white54, size: 36),
                                    SizedBox(height: 8),
                                    Text('Toque para escolher uma imagem', style: TextStyle(color: Colors.white54)),
                                  ],
                                ),
                              ),
                  ),
                ),
                const SizedBox(height: 24),
                TextFormField(
                  controller: _nomeController,
                  decoration: const InputDecoration(
                    labelText: 'Nome do produto',
                    prefixIcon: Icon(Icons.label_outline),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Informe o nome' : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _categoriaController,
                  decoration: const InputDecoration(
                    labelText: 'Categoria',
                    hintText: 'Ex: Armas curtas, Equipamentos...',
                    prefixIcon: Icon(Icons.category_outlined),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Informe a categoria' : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _precoController,
                  decoration: const InputDecoration(
                    labelText: 'Preço',
                    hintText: 'Ex: R\$ 2.450,00',
                    prefixIcon: Icon(Icons.attach_money),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Informe o preço' : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _descricaoController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Descrição',
                    alignLabelWithHint: true,
                    prefixIcon: Icon(Icons.notes_outlined),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Informe a descrição' : null,
                ),
                const SizedBox(height: 28),
                FilledButton(
                  onPressed: _salvando ? null : _salvar,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.all(16),
                    backgroundColor: _dourado,
                    foregroundColor: Colors.black,
                  ),
                  child: _salvando
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black),
                        )
                      : Text(_editando ? 'Salvar alterações' : 'Criar produto'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
