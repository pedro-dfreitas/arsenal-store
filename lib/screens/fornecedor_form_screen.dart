import 'dart:convert';
import 'package:flutter/material.dart';
import '../models/fornecedor.dart';
import '../services/fornecedor_api_service.dart';
import '../services/imagem_service.dart';
import '../utils/formatters.dart';

class FornecedorFormScreen extends StatefulWidget {
  const FornecedorFormScreen({super.key, this.fornecedor});

  /// Se vier preenchido, a tela abre em modo EDIÇÃO.
  /// Se vier nulo, abre em modo CRIAÇÃO.
  final Fornecedor? fornecedor;

  @override
  State<FornecedorFormScreen> createState() => _FornecedorFormScreenState();
}

class _FornecedorFormScreenState extends State<FornecedorFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _apiService = FornecedorApiService();
  final _imagemService = ImagemService();

  late final TextEditingController _nomeController;
  late final TextEditingController _telefoneController;
  late final TextEditingController _cidadeController;
  late final TextEditingController _categoriaController;

  String? _imagemBase64;
  bool _processandoImagem = false;
  bool _salvando = false;

  static const _dourado = Color(0xFFC8A951);
  static const _fundoCard = Color(0xFF1E2126);

  bool get _editando => widget.fornecedor != null;

  @override
  void initState() {
    super.initState();
    final f = widget.fornecedor;
    _nomeController = TextEditingController(text: f?.nome ?? '');
    _telefoneController = TextEditingController(text: f?.telefone ?? '');
    _cidadeController = TextEditingController(text: f?.cidade ?? '');
    _categoriaController = TextEditingController(text: f?.categoria ?? '');
    _imagemBase64 = (f?.imagemBase64.isNotEmpty ?? false) ? f!.imagemBase64 : null;
  }

  @override
  void dispose() {
    _nomeController.dispose();
    _telefoneController.dispose();
    _cidadeController.dispose();
    _categoriaController.dispose();
    super.dispose();
  }

  Future<void> _escolherImagem() async {
    setState(() => _processandoImagem = true);
    try {
      // O JSONBin gratuito limita o tamanho total do bin (~100 KB), então
      // aqui a imagem é reduzida e comprimida bem mais que nos produtos
      // (lado máximo 160px, qualidade 50) para ocupar poucos KB.
      final resultado = await _imagemService.selecionarEProcessarImagem(
        ladoMaximo: 160,
        qualidade: 50,
      );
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
      final fornecedor = Fornecedor(
        nome: _nomeController.text.trim(),
        telefone: _telefoneController.text.trim(),
        cidade: _cidadeController.text.trim(),
        categoria: _categoriaController.text.trim(),
        imagemBase64: _imagemBase64 ?? '',
      );

      if (_editando) {
        await _apiService.atualizar(widget.fornecedor!.id!, fornecedor);
      } else {
        await _apiService.criar(fornecedor);
      }

      if (mounted) {
        Navigator.pop(context, true);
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
      appBar: AppBar(title: Text(_editando ? 'Editar Fornecedor' : 'Novo Fornecedor')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Seletor / prévia da imagem
                Center(
                  child: GestureDetector(
                    onTap: _processandoImagem ? null : _escolherImagem,
                    child: Container(
                      width: 130,
                      height: 130,
                      decoration: BoxDecoration(
                        color: _fundoCard,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white24),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: _processandoImagem
                          ? const Center(child: CircularProgressIndicator(color: _dourado))
                          : _imagemBase64 != null
                              ? Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    Image.memory(
                                      base64Decode(_imagemBase64!),
                                      fit: BoxFit.cover,
                                    ),
                                    Positioned(
                                      right: 6,
                                      bottom: 6,
                                      child: Container(
                                        padding: const EdgeInsets.all(6),
                                        decoration: const BoxDecoration(
                                          color: _dourado,
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(Icons.edit, size: 14, color: Colors.black),
                                      ),
                                    ),
                                  ],
                                )
                              : const Center(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.add_a_photo_outlined, color: Colors.white54, size: 30),
                                      SizedBox(height: 6),
                                      Text('Foto', style: TextStyle(color: Colors.white54, fontSize: 12)),
                                    ],
                                  ),
                                ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                TextFormField(
                  controller: _nomeController,
                  decoration: const InputDecoration(
                    labelText: 'Nome do fornecedor',
                    prefixIcon: Icon(Icons.business_outlined),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Informe o nome';
                    }
                    if (value.trim().length < 3) {
                      return 'Nome muito curto';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _telefoneController,
                  keyboardType: TextInputType.phone,
                  inputFormatters: [TelefoneInputFormatter()],
                  decoration: const InputDecoration(
                    labelText: 'Telefone',
                    hintText: '(00) 00000-0000',
                    prefixIcon: Icon(Icons.phone_outlined),
                  ),
                  validator: (value) {
                    final digits = (value ?? '').replaceAll(RegExp(r'\D'), '');
                    if (digits.isEmpty) {
                      return 'Informe o telefone';
                    }
                    if (digits.length < 10) {
                      return 'Telefone incompleto';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _cidadeController,
                  decoration: const InputDecoration(
                    labelText: 'Cidade',
                    prefixIcon: Icon(Icons.location_city_outlined),
                  ),
                  validator: (value) =>
                      (value == null || value.trim().isEmpty) ? 'Informe a cidade' : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _categoriaController,
                  decoration: const InputDecoration(
                    labelText: 'Categoria fornecida',
                    hintText: 'Ex: Armas curtas, Munições...',
                    prefixIcon: Icon(Icons.category_outlined),
                  ),
                  validator: (value) =>
                      (value == null || value.trim().isEmpty) ? 'Informe a categoria' : null,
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
                      : Text(_editando ? 'Salvar alterações' : 'Cadastrar fornecedor'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
