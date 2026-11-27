import '../models/fornecedor.dart';
import 'jsonbin_client.dart';

/// Integração com uma API REST gratuita (JSONBin.io), usando
/// requisições HTTP (GET e PUT) para fazer o CRUD de Fornecedores.
///
/// O JSONBin guarda UM JSON por "bin" (não um recurso por item), então
/// este serviço trata a chave "fornecedores" do bin como uma lista:
/// para criar/editar/excluir um item, ele busca o bin, altera a lista
/// em memória e salva de volta. Os fornecedores ficam num bin só
/// deles ([JsonBinConfig.binFornecedores]), separado do carrinho.
class FornecedorApiService {
  final JsonBinClient _bin = JsonBinClient.doBin(JsonBinConfig.binFornecedores);

  static const String _chave = 'fornecedores';

  List<Fornecedor> _extrair(Map<String, dynamic> raiz) {
    final dynamic lista = raiz[_chave];
    if (lista is! List) return [];
    return lista
        .whereType<Map<String, dynamic>>()
        .map((item) => Fornecedor.fromJson(item))
        .toList();
  }

  void _gravar(Map<String, dynamic> raiz, List<Fornecedor> lista) {
    raiz[_chave] = lista.map((f) => f.toJson()).toList();
  }

  /// READ — busca a lista inteira de fornecedores salva no bin.
  Future<List<Fornecedor>> listar() => _bin.ler(_extrair);

  /// CREATE — adiciona um novo fornecedor à lista.
  Future<void> criar(Fornecedor fornecedor) {
    return _bin.alterar<void>((raiz) {
      final lista = _extrair(raiz);
      final novoId = DateTime.now().millisecondsSinceEpoch.toString();
      lista.add(fornecedor.copyWith(id: novoId));
      _gravar(raiz, lista);
    });
  }

  /// UPDATE — substitui os dados de um fornecedor existente pelo id.
  Future<void> atualizar(String id, Fornecedor fornecedor) {
    return _bin.alterar<void>((raiz) {
      final lista = _extrair(raiz);
      final index = lista.indexWhere((f) => f.id == id);
      if (index == -1) {
        throw Exception('Fornecedor não encontrado para atualizar.');
      }
      lista[index] = fornecedor.copyWith(id: id);
      _gravar(raiz, lista);
    });
  }

  /// DELETE — remove um fornecedor da lista pelo id.
  Future<void> excluir(String id) {
    return _bin.alterar<void>((raiz) {
      final lista = _extrair(raiz);
      lista.removeWhere((f) => f.id == id);
      _gravar(raiz, lista);
    });
  }
}
