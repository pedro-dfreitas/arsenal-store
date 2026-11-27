import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Mostra notificações dentro do app, no topo da tela, no estilo de
/// uma notificação do sistema (com a identidade visual da Arsenal
/// Store). Funciona em qualquer tela, porque usa a chave global do
/// Navigator registrada no MaterialApp.
class NotificacaoService {
  NotificacaoService._();

  static final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  static OverlayEntry? _atual;

  static void mostrar({
    required String titulo,
    required String mensagem,
    IconData icone = Icons.check_circle_outline,
    VoidCallback? aoTocar,
    Duration duracao = const Duration(seconds: 6),
  }) {
    final overlay = navigatorKey.currentState?.overlay;
    if (overlay == null) return;

    // Só uma notificação por vez: a nova substitui a anterior.
    if (_atual != null && _atual!.mounted) _atual!.remove();
    _atual = null;

    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _BannerNotificacao(
        titulo: titulo,
        mensagem: mensagem,
        icone: icone,
        duracao: duracao,
        aoTocar: aoTocar,
        aoFechar: () {
          if (entry.mounted) entry.remove();
          if (identical(_atual, entry)) _atual = null;
        },
      ),
    );

    _atual = entry;
    overlay.insert(entry);
    HapticFeedback.mediumImpact();
  }
}

class _BannerNotificacao extends StatefulWidget {
  const _BannerNotificacao({
    required this.titulo,
    required this.mensagem,
    required this.icone,
    required this.duracao,
    required this.aoFechar,
    this.aoTocar,
  });

  final String titulo;
  final String mensagem;
  final IconData icone;
  final Duration duracao;
  final VoidCallback aoFechar;
  final VoidCallback? aoTocar;

  @override
  State<_BannerNotificacao> createState() => _BannerNotificacaoState();
}

class _BannerNotificacaoState extends State<_BannerNotificacao>
    with SingleTickerProviderStateMixin {
  static const _dourado = Color(0xFFC8A951);
  static const _fundoCard = Color(0xFF1E2126);

  late final AnimationController _controller;
  late final Animation<Offset> _deslize;
  Timer? _timer;
  bool _fechando = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _deslize = Tween<Offset>(begin: const Offset(0, -1.3), end: Offset.zero).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutBack, reverseCurve: Curves.easeIn),
    );
    _controller.forward();
    _timer = Timer(widget.duracao, _fechar);
  }

  Future<void> _fechar() async {
    if (_fechando) return;
    _fechando = true;
    _timer?.cancel();
    if (mounted) await _controller.reverse();
    widget.aoFechar();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: SlideTransition(
                position: _deslize,
                child: FadeTransition(
                  opacity: _controller,
                  child: Material(
                    type: MaterialType.transparency,
                    child: GestureDetector(
                      onTap: () {
                        widget.aoTocar?.call();
                        _fechar();
                      },
                      // Arrastar para cima fecha a notificação.
                      onVerticalDragEnd: (detalhes) {
                        if ((detalhes.primaryVelocity ?? 0) < 0) _fechar();
                      },
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: _fundoCard,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: _dourado.withOpacity(0.5)),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.5),
                              blurRadius: 20,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 42,
                              height: 42,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(
                                  colors: [_dourado, Color(0xFF6B7A5E)],
                                ),
                              ),
                              child: Icon(widget.icone, color: Colors.black),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Row(
                                    children: [
                                      Icon(Icons.gpp_maybe_outlined, size: 12, color: _dourado),
                                      SizedBox(width: 4),
                                      Text(
                                        'ARSENAL STORE',
                                        style: TextStyle(
                                          color: _dourado,
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                          letterSpacing: 1.2,
                                        ),
                                      ),
                                      Spacer(),
                                      Text('agora', style: TextStyle(color: Colors.white38, fontSize: 10)),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    widget.titulo,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    widget.mensagem,
                                    style: const TextStyle(color: Colors.white70, fontSize: 13, height: 1.3),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
