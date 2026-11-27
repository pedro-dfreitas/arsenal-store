// Testes do campo de pesquisa. Rode com: flutter test
import 'package:flutter_test/flutter_test.dart';

import 'package:arsenal_store/services/produto_service.dart';
import 'package:arsenal_store/utils/busca.dart';

Produto _produto(String nome, String categoria, [String descricao = '']) => Produto(
      nome: nome,
      categoria: categoria,
      preco: 'R\$ 100,00',
      descricao: descricao,
      imagemBase64: '',
    );

void main() {
  final produtos = [
    _produto('Capacete Tático', 'Proteção', 'Capacete leve com trilhos laterais.'),
    _produto('Colete Balístico', 'Proteção', 'Nível III-A.'),
    _produto('Munição 9mm', 'Munição', 'Caixa com 50 unidades.'),
    _produto('Pistola G2C', 'Pistolas', 'Calibre 9mm, compacta.'),
    _produto('Pistola GX4', 'Pistolas', 'Calibre 9mm.'),
    _produto('Mira Telescópica', 'Acessórios', 'Aumento de 4x.'),
  ];

  List<String> nomes(List<Produto> lista) => lista.map((p) => p.nome).toList();

  test('campo vazio devolve todos os produtos', () {
    expect(buscarProdutos(produtos, '   '), produtos);
  });

  test('ignora acentos e maiúsculas', () {
    expect(nomes(buscarProdutos(produtos, 'MUNICAO')), ['Munição 9mm']);
    expect(nomes(buscarProdutos(produtos, 'tatico')), ['Capacete Tático']);
  });

  test('busca também na categoria e na descrição', () {
    expect(nomes(buscarProdutos(produtos, 'proteção')),
        containsAll(['Capacete Tático', 'Colete Balístico']));
    expect(nomes(buscarProdutos(produtos, 'trilhos')), ['Capacete Tático']);
  });

  test('várias palavras precisam aparecer todas', () {
    expect(nomes(buscarProdutos(produtos, 'pistola compacta')), ['Pistola G2C']);
  });

  test('quem tem o termo no nome aparece antes', () {
    // "9mm" está no nome da munição e só na descrição das pistolas.
    expect(buscarProdutos(produtos, '9mm').first.nome, 'Munição 9mm');
  });

  test('termo inexistente não traz resultados', () {
    expect(buscarProdutos(produtos, 'granada'), isEmpty);
  });
}
