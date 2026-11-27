import 'package:flutter/material.dart';

/// Botões "−  2  +" para escolher quantidade.
///
/// Com [permitirRemover], quando a quantidade é 1 o botão "−" vira uma
/// lixeira e chama [aoAlterar] com 0 (a tela decide remover o item).
class SeletorQuantidade extends StatelessWidget {
  const SeletorQuantidade({
    super.key,
    required this.quantidade,
    required this.aoAlterar,
    this.maximo = 99,
    this.permitirRemover = false,
    this.compacto = false,
  });

  final int quantidade;
  final ValueChanged<int> aoAlterar;
  final int maximo;
  final bool permitirRemover;
  final bool compacto;

  static const _dourado = Color(0xFFC8A951);

  Widget _botao({required IconData icone, required Color cor, VoidCallback? aoTocar, required String dica}) {
    return Tooltip(
      message: dica,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: aoTocar,
        child: Padding(
          padding: EdgeInsets.all(compacto ? 6 : 10),
          child: Icon(icone, size: compacto ? 16 : 20, color: aoTocar == null ? Colors.white24 : cor),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vaiRemover = permitirRemover && quantidade <= 1;
    final podeDiminuir = quantidade > 1 || permitirRemover;

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF14161A),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _botao(
            icone: vaiRemover ? Icons.delete_outline : Icons.remove,
            cor: vaiRemover ? Colors.redAccent : _dourado,
            dica: vaiRemover ? 'Remover' : 'Diminuir',
            aoTocar: podeDiminuir ? () => aoAlterar(quantidade - 1) : null,
          ),
          SizedBox(
            width: compacto ? 26 : 36,
            child: Text(
              '$quantidade',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: compacto ? 13 : 16,
              ),
            ),
          ),
          _botao(
            icone: Icons.add,
            cor: _dourado,
            dica: 'Aumentar',
            aoTocar: quantidade < maximo ? () => aoAlterar(quantidade + 1) : null,
          ),
        ],
      ),
    );
  }
}
