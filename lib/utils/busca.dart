import '../services/produto_service.dart';

/// Lógica do CAMPO DE PESQUISA (recurso de encontrabilidade).
///
/// A busca é feita localmente sobre a lista de produtos que já chega em
/// tempo real do Firestore, então o resultado aparece enquanto o usuário
/// digita, sem novas consultas ao banco.
///
/// Regras:
/// 1. Ignora maiúsculas/minúsculas e acentos ("municao" encontra "Munição").
/// 2. Procura no nome, na categoria e na descrição do produto.
/// 3. Com várias palavras, o produto precisa conter TODAS elas
///    ("pistola 9mm" só traz pistolas que mencionem 9mm).
/// 4. Os resultados são ordenados por relevância: o que bate no nome vem
///    antes do que bate só na descrição.

const _acentos = {
  'á': 'a', 'à': 'a', 'â': 'a', 'ã': 'a', 'ä': 'a',
  'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e',
  'í': 'i', 'ì': 'i', 'î': 'i', 'ï': 'i',
  'ó': 'o', 'ò': 'o', 'ô': 'o', 'õ': 'o', 'ö': 'o',
  'ú': 'u', 'ù': 'u', 'û': 'u', 'ü': 'u',
  'ç': 'c', 'ñ': 'n',
};

/// Deixa o texto em minúsculas, sem acentos e sem espaços repetidos.
String normalizarTexto(String texto) {
  final buffer = StringBuffer();
  for (final char in texto.toLowerCase().split('')) {
    buffer.write(_acentos[char] ?? char);
  }
  return buffer.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
}

/// Separa a busca em palavras-chave normalizadas.
List<String> extrairPalavras(String termo) {
  final normalizado = normalizarTexto(termo);
  if (normalizado.isEmpty) return const [];
  return normalizado.split(' ');
}

/// Pontuação de relevância de um produto para as palavras buscadas.
/// Retorna 0 quando o produto não contém todas as palavras.
int pontuarProduto(Produto produto, List<String> palavras) {
  final nome = normalizarTexto(produto.nome);
  final categoria = normalizarTexto(produto.categoria);
  final descricao = normalizarTexto(produto.descricao);
  final palavrasDoNome = nome.split(' ');

  var pontos = 0;
  for (final palavra in palavras) {
    var pontosDaPalavra = 0;

    if (nome.contains(palavra)) {
      pontosDaPalavra += 5;
      // Bônus quando alguma palavra do nome começa com o termo
      // ("pis" → "Pistola G2C").
      if (palavrasDoNome.any((p) => p.startsWith(palavra))) pontosDaPalavra += 3;
    }
    if (categoria.contains(palavra)) pontosDaPalavra += 3;
    if (descricao.contains(palavra)) pontosDaPalavra += 1;

    // Uma palavra que não aparece em lugar nenhum elimina o produto.
    if (pontosDaPalavra == 0) return 0;
    pontos += pontosDaPalavra;
  }
  return pontos;
}

/// Filtra e ordena os produtos de acordo com o texto digitado.
/// Com o campo vazio, devolve a lista original (ordenada por nome).
List<Produto> buscarProdutos(List<Produto> produtos, String termo) {
  final palavras = extrairPalavras(termo);
  if (palavras.isEmpty) return produtos;

  final pontuados = <MapEntry<Produto, int>>[];
  for (final produto in produtos) {
    final pontos = pontuarProduto(produto, palavras);
    if (pontos > 0) pontuados.add(MapEntry(produto, pontos));
  }

  pontuados.sort((a, b) {
    final porPontos = b.value.compareTo(a.value);
    if (porPontos != 0) return porPontos;
    return normalizarTexto(a.key.nome).compareTo(normalizarTexto(b.key.nome));
  });

  return pontuados.map((e) => e.key).toList();
}
