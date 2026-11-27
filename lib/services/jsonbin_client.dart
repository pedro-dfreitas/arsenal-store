import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;

/// Configuração dos bins do JSONBin usados pelo app.
///
/// Cada parte do app usa o seu próprio bin:
///
/// Bin de fornecedores:
/// { "fornecedores": [ ... ] }
///
/// Bin do carrinho:
/// {
///   "carrinhos": { "<uid>": [ ...itens... ] },
///   "pedidos":   { "<uid>": [ ...pedidos... ] }
/// }
class JsonBinConfig {
  static const String binFornecedores = '6abf96a2ac6210605a0c1698';
  static const String binCarrinho = '6af6f120ffd5d16053be6e47';

  static const String masterKey =
      r'$2a$10$ZphsJEEZOC5/46ZqGvGxpObTaIei.gmTvU894CAra6SkjtpqWYojO';
}

/// Cliente HTTP genérico para um bin do JSONBin.io.
///
/// O JSONBin guarda UM JSON por bin, então toda alteração é um
/// "ler tudo → alterar em memória → salvar tudo". Este cliente:
/// - preserva as chaves que não pertencem a quem está alterando
///   (por exemplo, salvar o carrinho não apaga os pedidos);
/// - coloca as operações numa FILA, para que dois cliques rápidos não
///   leiam o mesmo estado e um sobrescreva o outro.
class JsonBinClient {
  JsonBinClient._(this.binId);

  /// Uma instância (e uma fila) por bin, compartilhada pelo app todo.
  static final Map<String, JsonBinClient> _instancias = {};

  factory JsonBinClient.doBin(String binId) {
    return _instancias.putIfAbsent(binId, () => JsonBinClient._(binId));
  }

  final String binId;

  Future<void> _fila = Future.value();

  String get _url => 'https://api.jsonbin.io/v3/b/$binId';

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        'X-Master-Key': JsonBinConfig.masterKey,
        // Pede para a API devolver só o conteúdo salvo, sem metadados extras.
        'X-Bin-Meta': 'false',
      };

  /// Executa [tarefa] depois que todas as anteriores terminarem.
  Future<T> _enfileirar<T>(Future<T> Function() tarefa) {
    final completer = Completer<T>();
    _fila = _fila.then((_) async {
      try {
        completer.complete(await tarefa());
      } catch (e, stack) {
        completer.completeError(e, stack);
      }
    });
    return completer.future;
  }

  Future<Map<String, dynamic>> _lerRaiz() async {
    final resposta = await http.get(Uri.parse(_url), headers: _headers);

    if (resposta.statusCode != 200) {
      throw Exception('Erro ao acessar o servidor (status ${resposta.statusCode})');
    }

    if (resposta.body.trim().isEmpty) return <String, dynamic>{};

    final dynamic dados = jsonDecode(resposta.body);
    if (dados is! Map<String, dynamic>) return <String, dynamic>{};

    // Por segurança, trata também o caso de vir embrulhado em {"record": {...}}.
    final dynamic record = dados['record'];
    if (record is Map<String, dynamic>) {
      return Map<String, dynamic>.from(record);
    }
    return Map<String, dynamic>.from(dados);
  }

  Future<void> _salvarRaiz(Map<String, dynamic> raiz) async {
    final resposta = await http.put(
      Uri.parse(_url),
      headers: _headers,
      body: jsonEncode(raiz),
    );

    if (resposta.statusCode == 413 || resposta.statusCode == 422) {
      throw Exception(
        'O bin do JSONBin atingiu o limite de tamanho do plano gratuito '
        '(~100 KB). Exclua registros antigos ou use fotos menores.',
      );
    }

    if (resposta.statusCode != 200) {
      throw Exception('Erro ao salvar no servidor (status ${resposta.statusCode})');
    }
  }

  /// READ — lê o bin e devolve o que [extrair] tirar dele.
  Future<T> ler<T>(T Function(Map<String, dynamic> raiz) extrair) {
    return _enfileirar(() async => extrair(await _lerRaiz()));
  }

  /// CREATE / UPDATE / DELETE — lê o bin, deixa [alterar] mexer no
  /// mapa em memória e salva o bin inteiro de volta. Se [alterar]
  /// lançar uma exceção, nada é salvo.
  Future<T> alterar<T>(T Function(Map<String, dynamic> raiz) alterar) {
    return _enfileirar(() async {
      final raiz = await _lerRaiz();
      final resultado = alterar(raiz);
      await _salvarRaiz(raiz);
      return resultado;
    });
  }
}
