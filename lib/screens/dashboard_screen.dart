import 'dart:convert';
import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../services/usuario_service.dart';
import '../services/produto_service.dart';
import '../services/carrinho_controller.dart';
import '../utils/formatters.dart';
import '../utils/busca.dart';
import '../widgets/seletor_quantidade.dart';
import 'produtos_admin_screen.dart';
import 'fornecedores_list_screen.dart';
import 'carrinho_screen.dart';
import 'pedidos_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final _authService = AuthService();
  final _usuarioService = UsuarioService();
  final _produtoService = ProdutoService();
  final _carrinho = CarrinhoController.instance;

  Map<String, dynamic>? _dadosUsuario;
  bool _carregandoUsuario = true;
  int _tabAtual = 0;
  String _categoriaFiltro = 'Todos';

  // Campo de pesquisa (recurso de encontrabilidade).
  final _buscaController = TextEditingController();
  final _buscaFocus = FocusNode();
  String _termoBusca = '';

  // O stream é criado uma única vez. Se fosse criado dentro do build(),
  // cada letra digitada na busca abriria uma nova conexão com o Firestore.
  late Stream<List<Produto>> _produtosStream;

  @override
  void initState() {
    super.initState();
    _produtosStream = _produtoService.streamProdutos();
    _carregarUsuario();
    // Carrega o carrinho do usuário logado (JSONBin) depois do 1º frame.
    WidgetsBinding.instance.addPostFrameCallback((_) => _carrinho.carregar());
  }

  @override
  void dispose() {
    _buscaController.dispose();
    _buscaFocus.dispose();
    super.dispose();
  }

  void _aoDigitarBusca(String texto) {
    setState(() => _termoBusca = texto);
  }

  void _limparBusca() {
    _buscaController.clear();
    setState(() => _termoBusca = '');
  }

  /// Limpa a busca e volta a categoria para "Todos".
  void _limparFiltros() {
    _buscaController.clear();
    setState(() {
      _termoBusca = '';
      _categoriaFiltro = 'Todos';
    });
  }

  Future<void> _carregarUsuario() async {
    final user = _authService.currentUser;
    if (user != null) {
      final dados = await _usuarioService.buscarUsuario(user.uid);
      if (mounted) {
        setState(() {
          _dadosUsuario = dados;
          _carregandoUsuario = false;
        });
      }
    } else {
      setState(() => _carregandoUsuario = false);
    }
  }

  Future<void> _sair() async {
    await _authService.signOut();
    _carrinho.resetar();
    if (mounted) {
      Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
    }
  }

  static const _dourado = Color(0xFFC8A951);
  static const _fundoCard = Color(0xFF1E2126);

  void _abrirCarrinho() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const CarrinhoScreen()),
    );
  }

  Future<void> _adicionarAoCarrinho(Produto produto, {int quantidade = 1}) async {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          quantidade == 1
              ? '${produto.nome} adicionado ao carrinho.'
              : '$quantidade× ${produto.nome} adicionados ao carrinho.',
        ),
        duration: const Duration(seconds: 2),
        action: SnackBarAction(label: 'VER', textColor: _dourado, onPressed: _abrirCarrinho),
      ),
    );

    try {
      await _carrinho.adicionarProduto(produto, quantidade: quantidade);
    } catch (e) {
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(content: Text('Não foi possível adicionar: ${mensagemDeErro(e)}')),
      );
    }
  }

  /// Detalhes do produto com escolha de quantidade.
  void _mostrarDetalhes(Produto produto) {
    var quantidade = 1;
    final precoUnitario = converterPreco(produto.preco);

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF1A1D22),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) => SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    height: 200,
                    color: const Color(0xFFF4F1E8),
                    padding: const EdgeInsets.all(12),
                    child: _imagemProduto(produto),
                  ),
                ),
                const SizedBox(height: 16),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: _dourado,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      produto.categoria,
                      style: const TextStyle(color: Colors.black, fontSize: 11, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  produto.nome,
                  style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  produto.preco,
                  style: const TextStyle(color: _dourado, fontSize: 18, fontWeight: FontWeight.bold),
                ),
                if (produto.descricao.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    produto.descricao,
                    style: const TextStyle(color: Colors.white70, height: 1.4),
                  ),
                ],
                const SizedBox(height: 20),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Quantidade',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                      ),
                    ),
                    SeletorQuantidade(
                      quantidade: quantidade,
                      aoAlterar: (nova) => setSheetState(() => quantidade = nova),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: () {
                    Navigator.pop(sheetContext);
                    _adicionarAoCarrinho(produto, quantidade: quantidade);
                  },
                  icon: const Icon(Icons.add_shopping_cart),
                  label: Text('Adicionar • ${formatarMoeda(precoUnitario * quantidade)}'),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.all(16),
                    backgroundColor: _dourado,
                    foregroundColor: Colors.black,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _imagemProduto(Produto produto) {
    if (produto.imagemBase64.isNotEmpty) {
      return Image.memory(base64Decode(produto.imagemBase64), fit: BoxFit.contain);
    }
    if (produto.imagemUrlLegado.isNotEmpty) {
      return Image.network(produto.imagemUrlLegado, fit: BoxFit.contain);
    }
    return const Center(
      child: Icon(Icons.image_not_supported_outlined, color: Colors.black26, size: 28),
    );
  }

  String _tituloDaLista({required bool buscando, required int quantidade}) {
    final naCategoria = _categoriaFiltro == 'Todos' ? '' : ' em $_categoriaFiltro';
    if (buscando) {
      return 'Resultados para "${_termoBusca.trim()}"$naCategoria ($quantidade)';
    }
    return 'Catálogo$naCategoria ($quantidade)';
  }

  @override
  Widget build(BuildContext context) {
    final user = _authService.currentUser;
    final nome = _dadosUsuario?['nome'] ?? user?.email?.split('@').first ?? 'Usuário';
    final primeiroNome = nome.toString().split(' ').first;

    return Scaffold(
      body: _carregandoUsuario
          ? const Center(child: CircularProgressIndicator(color: _dourado))
          : SafeArea(
              child: StreamBuilder<List<Produto>>(
                stream: _produtosStream,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          'Erro ao carregar produtos:\n${snapshot.error}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.white70),
                        ),
                      ),
                    );
                  }

                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator(color: _dourado));
                  }

                  final produtos = snapshot.data!;
                  final categorias = <String>{'Todos', ...produtos.map((p) => p.categoria)}.toList();
                  final produtosDaCategoria = _categoriaFiltro == 'Todos'
                      ? produtos
                      : produtos.where((p) => p.categoria == _categoriaFiltro).toList();
                  // A busca por palavras-chave é aplicada em cima da categoria
                  // escolhida, então os dois recursos funcionam juntos.
                  final produtosFiltrados = buscarProdutos(produtosDaCategoria, _termoBusca);
                  final buscando = extrairPalavras(_termoBusca).isNotEmpty;

                  return RefreshIndicator(
                    onRefresh: () async => setState(() {
                      _produtosStream = _produtoService.streamProdutos();
                    }),
                    color: _dourado,
                    child: CustomScrollView(
                      slivers: [
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Bem-vindo de volta,',
                                        style: TextStyle(color: Colors.white60, fontSize: 13),
                                      ),
                                      Text(
                                        primeiroNome,
                                        style: const TextStyle(
                                          fontSize: 24,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                ListenableBuilder(
                                  listenable: _carrinho,
                                  builder: (context, _) {
                                    final qtd = _carrinho.quantidadeTotal;
                                    return IconButton(
                                      onPressed: _abrirCarrinho,
                                      tooltip: 'Carrinho',
                                      icon: Badge(
                                        isLabelVisible: qtd > 0,
                                        label: Text(qtd > 99 ? '99+' : '$qtd'),
                                        backgroundColor: _dourado,
                                        textColor: Colors.black,
                                        child: const Icon(Icons.shopping_cart_outlined, color: Colors.white70),
                                      ),
                                    );
                                  },
                                ),
                                IconButton(
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(builder: (_) => const ProdutosAdminScreen()),
                                    );
                                  },
                                  icon: const Icon(Icons.inventory_2_outlined, color: Colors.white70),
                                  tooltip: 'Gerenciar produtos',
                                ),
                                IconButton(
                                  onPressed: _sair,
                                  icon: const Icon(Icons.logout, color: Colors.white70),
                                  tooltip: 'Sair',
                                ),
                                GestureDetector(
                                  onTap: () => Navigator.pushNamed(context, '/perfil'),
                                  child: Container(
                                    width: 44,
                                    height: 44,
                                    decoration: const BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: LinearGradient(
                                        colors: [_dourado, Color(0xFF6B7A5E)],
                                      ),
                                    ),
                                    child: const Icon(Icons.person, color: Colors.black),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                            child: _CampoBusca(
                              controller: _buscaController,
                              focusNode: _buscaFocus,
                              aoDigitar: _aoDigitarBusca,
                              aoLimpar: _limparBusca,
                            ),
                          ),
                        ),
                        // O banner some durante a busca para os resultados
                        // ficarem logo abaixo do campo.
                        if (!buscando)
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                              child: Container(
                                height: 130,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(18),
                                  gradient: const LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [Color(0xFF3E4A3D), Color(0xFF1A1D22)],
                                  ),
                                ),
                                child: Stack(
                                  children: [
                                    Positioned(
                                      right: -10,
                                      bottom: -10,
                                      child: Icon(
                                        Icons.gpp_maybe_outlined,
                                        size: 120,
                                        color: Colors.white.withOpacity(0.06),
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.all(20),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Text(
                                            'Novidades da semana',
                                            style: TextStyle(
                                              color: Colors.white.withOpacity(0.7),
                                              fontSize: 12,
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          const Text(
                                            'Até 15% OFF em\nequipamentos táticos',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 18,
                                              fontWeight: FontWeight.bold,
                                              height: 1.2,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        if (buscando) const SliverToBoxAdapter(child: SizedBox(height: 16)),
                        SliverToBoxAdapter(
                          child: SizedBox(
                            height: 40,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              padding: const EdgeInsets.symmetric(horizontal: 20),
                              itemCount: categorias.length,
                              separatorBuilder: (_, __) => const SizedBox(width: 8),
                              itemBuilder: (context, index) {
                                final categoria = categorias[index];
                                final selecionado = categoria == _categoriaFiltro;
                                return ChoiceChip(
                                  label: Text(categoria),
                                  selected: selecionado,
                                  onSelected: (_) => setState(() => _categoriaFiltro = categoria),
                                  backgroundColor: _fundoCard,
                                  selectedColor: _dourado,
                                  labelStyle: TextStyle(
                                    color: selecionado ? Colors.black : Colors.white70,
                                    fontWeight: selecionado ? FontWeight.bold : FontWeight.normal,
                                    fontSize: 13,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(20),
                                    side: BorderSide.none,
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                        const SliverToBoxAdapter(child: SizedBox(height: 20)),
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: Text(
                              _tituloDaLista(
                                buscando: buscando,
                                quantidade: produtosFiltrados.length,
                              ),
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                        const SliverToBoxAdapter(child: SizedBox(height: 12)),
                        if (produtos.isNotEmpty && produtosFiltrados.isEmpty)
                          SliverToBoxAdapter(
                            child: _NenhumResultado(
                              termo: _termoBusca.trim(),
                              categoria: _categoriaFiltro,
                              aoLimpar: _limparFiltros,
                            ),
                          )
                        else if (produtosFiltrados.isEmpty)
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 40),
                              child: Column(
                                children: [
                                  Icon(Icons.inventory_2_outlined, size: 48, color: Colors.white.withOpacity(0.3)),
                                  const SizedBox(height: 12),
                                  const Text(
                                    'Nenhum produto cadastrado ainda.\nToque no ícone de caixa no topo para adicionar.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(color: Colors.white54),
                                  ),
                                ],
                              ),
                            ),
                          )
                        else
                          SliverPadding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            sliver: SliverGrid(
                              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 3,
                                mainAxisSpacing: 14,
                                crossAxisSpacing: 14,
                                childAspectRatio: 0.78,
                              ),
                              delegate: SliverChildBuilderDelegate(
                                (context, index) => _ProductCard(
                                  produto: produtosFiltrados[index],
                                  imagemBuilder: _imagemProduto,
                                  onTap: () => _mostrarDetalhes(produtosFiltrados[index]),
                                  onAdicionar: () => _adicionarAoCarrinho(produtosFiltrados[index]),
                                ),
                                childCount: produtosFiltrados.length,
                              ),
                            ),
                          ),
                        // Espaço extra para o botão flutuante do carrinho.
                        const SliverToBoxAdapter(child: SizedBox(height: 90)),
                      ],
                    ),
                  );
                },
              ),
            ),
      floatingActionButton: ListenableBuilder(
        listenable: _carrinho,
        builder: (context, _) {
          final qtd = _carrinho.quantidadeTotal;
          if (qtd == 0) return const SizedBox.shrink();
          return FloatingActionButton.extended(
            onPressed: _abrirCarrinho,
            backgroundColor: _dourado,
            foregroundColor: Colors.black,
            icon: const Icon(Icons.shopping_cart_outlined),
            label: Text(
              '$qtd ${qtd == 1 ? 'item' : 'itens'} • ${formatarMoeda(_carrinho.total)}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          );
        },
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabAtual,
        onDestinationSelected: (index) async {
          setState(() => _tabAtual = index);
          if (index == 1) {
            // Aba "Catálogo": leva direto ao campo de pesquisa.
            _buscaFocus.requestFocus();
          } else if (index == 2) {
            await Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const FornecedoresListScreen()),
            );
            if (mounted) setState(() => _tabAtual = 0);
          } else if (index == 3) {
            await Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const PedidosScreen()),
            );
            if (mounted) setState(() => _tabAtual = 0);
          } else if (index == 4) {
            Navigator.pushNamed(context, '/perfil');
          }
        },
        backgroundColor: const Color(0xFF1A1D22),
        indicatorColor: _dourado.withOpacity(0.2),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home, color: _dourado), label: 'Início'),
          NavigationDestination(icon: Icon(Icons.grid_view_outlined), selectedIcon: Icon(Icons.grid_view, color: _dourado), label: 'Catálogo'),
          NavigationDestination(icon: Icon(Icons.local_shipping_outlined), selectedIcon: Icon(Icons.local_shipping, color: _dourado), label: 'Fornecedores'),
          NavigationDestination(icon: Icon(Icons.shopping_bag_outlined), selectedIcon: Icon(Icons.shopping_bag, color: _dourado), label: 'Pedidos'),
          NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person, color: _dourado), label: 'Perfil'),
        ],
      ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({
    required this.produto,
    required this.imagemBuilder,
    required this.onTap,
    required this.onAdicionar,
  });

  final Produto produto;
  final Widget Function(Produto) imagemBuilder;
  final VoidCallback onTap;
  final VoidCallback onAdicionar;

  static const _dourado = Color(0xFFC8A951);
  static const _fundoCard = Color(0xFF1E2126);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
      decoration: BoxDecoration(
        color: _fundoCard,
        borderRadius: BorderRadius.circular(16),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                Container(
                  color: const Color(0xFFF4F1E8),
                  padding: const EdgeInsets.all(8),
                  child: imagemBuilder(produto),
                ),
                Positioned(
                  top: 6,
                  right: 6,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.45),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.favorite_border, size: 13, color: Colors.white),
                  ),
                ),
                Positioned(
                  top: 6,
                  left: 6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                    decoration: BoxDecoration(
                      color: _dourado,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      produto.categoria,
                      style: const TextStyle(color: Colors.black, fontSize: 8, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  produto.nome,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        produto.preco,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: _dourado,
                          fontWeight: FontWeight.bold,
                          fontSize: 11,
                        ),
                      ),
                    ),
                    Tooltip(
                      message: 'Adicionar ao carrinho',
                      child: Material(
                        color: _dourado,
                        borderRadius: BorderRadius.circular(6),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(6),
                          onTap: onAdicionar,
                          child: const Padding(
                            padding: EdgeInsets.all(4),
                            child: Icon(Icons.add_shopping_cart, size: 13, color: Colors.black),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
      ),
    );
  }
}

/// Campo de pesquisa exibido no topo do catálogo.
class _CampoBusca extends StatelessWidget {
  const _CampoBusca({
    required this.controller,
    required this.focusNode,
    required this.aoDigitar,
    required this.aoLimpar,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> aoDigitar;
  final VoidCallback aoLimpar;

  static const _dourado = Color(0xFFC8A951);
  static const _fundoCard = Color(0xFF1E2126);

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      focusNode: focusNode,
      onChanged: aoDigitar,
      textInputAction: TextInputAction.search,
      onSubmitted: (_) => focusNode.unfocus(),
      onTapOutside: (_) => focusNode.unfocus(),
      cursorColor: _dourado,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        hintText: 'Buscar por nome, categoria ou descrição',
        hintStyle: const TextStyle(color: Colors.white38, fontSize: 14),
        prefixIcon: const Icon(Icons.search, color: Colors.white54),
        suffixIcon: ValueListenableBuilder<TextEditingValue>(
          valueListenable: controller,
          builder: (context, valor, _) => valor.text.isEmpty
              ? const SizedBox.shrink()
              : IconButton(
                  onPressed: aoLimpar,
                  tooltip: 'Limpar busca',
                  icon: const Icon(Icons.close, color: Colors.white54),
                ),
        ),
        filled: true,
        fillColor: _fundoCard,
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _dourado, width: 1.5),
        ),
      ),
    );
  }
}

/// Mensagem mostrada quando a busca/categoria não encontra nenhum produto.
class _NenhumResultado extends StatelessWidget {
  const _NenhumResultado({
    required this.termo,
    required this.categoria,
    required this.aoLimpar,
  });

  final String termo;
  final String categoria;
  final VoidCallback aoLimpar;

  static const _dourado = Color(0xFFC8A951);

  @override
  Widget build(BuildContext context) {
    final emCategoria = categoria == 'Todos' ? '' : ' em "$categoria"';
    final mensagem = termo.isEmpty
        ? 'Nenhum produto$emCategoria.'
        : 'Nenhum produto encontrado para "$termo"$emCategoria.';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 40),
      child: Column(
        children: [
          Icon(Icons.search_off, size: 48, color: Colors.white.withOpacity(0.3)),
          const SizedBox(height: 12),
          Text(
            mensagem,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          const Text(
            'Confira a ortografia, use menos palavras ou procure em todas as categorias.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white54, fontSize: 13),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: aoLimpar,
            icon: const Icon(Icons.filter_alt_off_outlined),
            label: const Text('Limpar busca e filtros'),
            style: OutlinedButton.styleFrom(
              foregroundColor: _dourado,
              side: const BorderSide(color: _dourado),
            ),
          ),
        ],
      ),
    );
  }
}
