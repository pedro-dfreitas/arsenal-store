import 'dart:convert';
import 'package:flutter/material.dart';
import '../models/fornecedor.dart';
import '../services/fornecedor_api_service.dart';
import 'fornecedor_form_screen.dart';

class FornecedoresListScreen extends StatefulWidget {
  const FornecedoresListScreen({super.key});

  @override
  State<FornecedoresListScreen> createState() => _FornecedoresListScreenState();
}

class _FornecedoresListScreenState extends State<FornecedoresListScreen> {
  final _apiService = FornecedorApiService();

  late Future<List<Fornecedor>> _futureFornecedores;

  static const _dourado = Color(0xFFC8A951);
  static const _fundoCard = Color(0xFF1E2126);

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  void _carregar() {
    setState(() {
      _futureFornecedores = _apiService.listar();
    });
  }

  Future<void> _abrirFormulario({Fornecedor? fornecedor}) async {
    final alterou = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => FornecedorFormScreen(fornecedor: fornecedor)),
    );
    if (alterou == true) _carregar();
  }

  Future<void> _confirmarExclusao(Fornecedor fornecedor) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: _fundoCard,
        title: const Text('Excluir fornecedor', style: TextStyle(color: Colors.white)),
        content: Text(
          'Tem certeza que deseja excluir "${fornecedor.nome}"?',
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

    if (confirmar != true) return;

    try {
      await _apiService.excluir(fornecedor.id!);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Fornecedor excluído.')),
        );
      }
      _carregar();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao excluir: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Fornecedores')),
      body: RefreshIndicator(
        color: _dourado,
        onRefresh: () async => _carregar(),
        child: FutureBuilder<List<Fornecedor>>(
          future: _futureFornecedores,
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
                          'Erro ao carregar fornecedores:\n${snapshot.error}',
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

            final fornecedores = snapshot.data ?? [];

            if (fornecedores.isEmpty) {
              return ListView(
                children: const [
                  Padding(
                    padding: EdgeInsets.all(40),
                    child: Column(
                      children: [
                        Icon(Icons.local_shipping_outlined, color: Colors.white38, size: 40),
                        SizedBox(height: 12),
                        Text(
                          'Nenhum fornecedor cadastrado ainda.\nToque no + para adicionar.',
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
              itemCount: fornecedores.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final fornecedor = fornecedores[index];
                return Card(
                  color: _fundoCard,
                  margin: EdgeInsets.zero,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: ListTile(
                    contentPadding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
                    leading: fornecedor.imagemBase64.isNotEmpty
                        ? CircleAvatar(
                            radius: 24,
                            backgroundColor: const Color(0xFF3E4A3D),
                            backgroundImage: MemoryImage(base64Decode(fornecedor.imagemBase64)),
                          )
                        : const CircleAvatar(
                            radius: 24,
                            backgroundColor: Color(0xFF3E4A3D),
                            child: Icon(Icons.local_shipping_outlined, color: _dourado),
                          ),
                    title: Text(fornecedor.nome, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(
                      '${fornecedor.categoria} • ${fornecedor.cidade}\n${fornecedor.telefone}',
                      style: const TextStyle(color: Colors.white70),
                    ),
                    isThreeLine: true,
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit_outlined, color: _dourado),
                          tooltip: 'Editar',
                          onPressed: () => _abrirFormulario(fornecedor: fornecedor),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                          tooltip: 'Excluir',
                          onPressed: () => _confirmarExclusao(fornecedor),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: _dourado,
        foregroundColor: Colors.black,
        onPressed: () => _abrirFormulario(),
        child: const Icon(Icons.add),
      ),
    );
  }
}
