# Arsenal Store

Loja virtual de equipamentos táticos desenvolvida em Flutter, com login,
catálogo de produtos, carrinho de compras, pedidos e cadastro de fornecedores.

Projeto da disciplina **Projeto de Encontrabilidade** — Tecnologia em Sistemas para Internet.

## Integrantes

- Pedro Daniel Freitas da Costa
- Higor Junior Quirino Almeida da Cruz

## Tecnologias utilizadas

- **Flutter / Dart** — interface do aplicativo (Android, iOS e Web)
- **Firebase Authentication** — login e cadastro de usuários
- **Cloud Firestore** — produtos e dados dos usuários, em tempo real
- **JSONBin.io** (via pacote `http`) — carrinho, pedidos e fornecedores
- **image_picker / image** — envio e compressão das fotos dos produtos

## Como executar

1. Instale o [Flutter SDK](https://docs.flutter.dev/get-started/install) (Dart 3 ou superior).
2. Clone o repositório e entre na pasta do projeto.
3. Baixe as dependências:
   ```bash
   flutter pub get
   ```
4. Rode o aplicativo em um emulador, celular conectado ou no navegador:
   ```bash
   flutter run            # dispositivo/emulador
   flutter run -d chrome  # navegador
   ```
5. Para rodar os testes do campo de pesquisa:
   ```bash
   flutter test
   ```

## Recursos de encontrabilidade implementados

### 1. Campo de pesquisa

Fica no topo da tela inicial, logo abaixo da saudação. A aba **Catálogo** da
barra inferior também leva direto para ele.

Como funciona:

- Os resultados aparecem **enquanto o usuário digita**, sem precisar apertar um botão.
- Procura a palavra-chave no **nome**, na **categoria** e na **descrição** do produto.
- **Ignora acentos e maiúsculas**: digitar `municao` encontra "Munição 9mm".
- Com **várias palavras**, mostra só os produtos que têm todas elas
  (`pistola compacta` traz apenas as pistolas compactas).
- Ordena por **relevância**: o que tem o termo no nome aparece antes do que
  tem o termo só na descrição.
- Mostra o título “Resultados para "termo" (quantidade)” e, quando nada é
  encontrado, uma mensagem com o botão **Limpar busca e filtros**.
- O botão **X** dentro do campo apaga a busca.

Como foi desenvolvido:

- A lógica fica em `lib/utils/busca.dart` (funções `normalizarTexto`,
  `extrairPalavras`, `pontuarProduto` e `buscarProdutos`). Ela trabalha sobre a
  lista de produtos que já chega em tempo real do Firestore, então não faz
  novas consultas ao banco a cada letra.
- A interface fica em `lib/screens/dashboard_screen.dart` (widgets `_CampoBusca`
  e `_NenhumResultado`).
- Os testes automatizados estão em `test/busca_test.dart`.

### 2. Menu de navegação por categorias

Logo abaixo do banner, uma faixa de botões lista as categorias dos produtos
cadastrados (montada automaticamente a partir do Firestore). Ao tocar em uma
categoria, o catálogo mostra apenas os produtos dela; **Todos** volta a mostrar
tudo. A barra inferior organiza o restante do app em seções (Início, Catálogo,
Fornecedores, Pedidos e Perfil).

### Os dois recursos juntos

A pesquisa é aplicada **dentro da categoria selecionada**. Por exemplo, com a
categoria "Pistolas" marcada, buscar `9mm` mostra só as pistolas 9mm, e o
título indica “Resultados para "9mm" em Pistolas”.

## Carrinho de compras (JSONBin)

O carrinho e o histórico de pedidos são salvos no JSONBin.io, por usuário
(uid do Firebase Auth), num bin separado do bin de fornecedores.
Os ids dos dois bins ficam em `lib/services/jsonbin_client.dart`
(`JsonBinConfig.binFornecedores` e `JsonBinConfig.binCarrinho`).

Formato do bin do carrinho:

```json
{
  "carrinhos": { "<uid>": [ { "id", "produtoId", "nome", "categoria", "precoTexto", "precoUnitario", "quantidade", "adicionadoEm" } ] },
  "pedidos":   { "<uid>": [ { "id", "itens", "total", "formaPagamento", "status", "criadoEm" } ] }
}
```

CRUD do carrinho (`lib/services/carrinho_api_service.dart`):

- **Create**: adicionar produto (pelo botão do card ou pelos detalhes, com quantidade)
- **Read**: listar itens do carrinho
- **Update**: alterar a quantidade de um item
- **Delete**: remover um item (com "Desfazer") ou esvaziar o carrinho

Ao finalizar a compra, o carrinho vira um pedido (numa única gravação), o
carrinho é esvaziado e o app mostra uma notificação de compra concluída.
Tocar na notificação abre "Meus Pedidos".
