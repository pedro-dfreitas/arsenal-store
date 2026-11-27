import 'package:flutter/services.dart';

class TelefoneInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (digits.length > 11) digits = digits.substring(0, 11);

    var newText = '';
    if (digits.isNotEmpty) {
      newText = '(';
      if (digits.length >= 2) {
        newText += '${digits.substring(0, 2)}) ';
        final rest = digits.substring(2);
        if (rest.length > 5) {
          newText += '${rest.substring(0, 5)}-${rest.substring(5)}';
        } else {
          newText += rest;
        }
      } else {
        newText += digits;
      }
    }

    return TextEditingValue(
      text: newText,
      selection: TextSelection.collapsed(offset: newText.length),
    );
  }
}

class NomeInputFormatter extends TextInputFormatter {
  static final _regex = RegExp(r'[a-zA-ZÀ-ÿ\s]');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final filtered =
        newValue.text.split('').where((c) => _regex.hasMatch(c)).join();
    return newValue.copyWith(
      text: filtered,
      selection: TextSelection.collapsed(offset: filtered.length),
    );
  }
}

/// Converte um preço digitado como texto (ex: "R$ 2.450,00",
/// "2450", "2450.90") para número.
double converterPreco(String texto) {
  var limpo = texto.replaceAll(RegExp(r'[^0-9,.]'), '');
  if (limpo.isEmpty) return 0;

  if (limpo.contains(',')) {
    // Formato brasileiro: ponto = milhar, vírgula = decimal.
    limpo = limpo.replaceAll('.', '').replaceAll(',', '.');
  } else if (limpo.contains('.')) {
    final partes = limpo.split('.');
    if (partes.last.length == 3) {
      // "2.450" → ponto de milhar.
      limpo = partes.join();
    } else {
      // "2450.90" → último ponto é decimal.
      limpo = '${partes.sublist(0, partes.length - 1).join()}.${partes.last}';
    }
  }

  return double.tryParse(limpo) ?? 0;
}

/// Formata um valor como moeda brasileira: 2450.5 → "R$ 2.450,50".
String formatarMoeda(double valor) {
  final centavosTotais = (valor.abs() * 100).round();
  final reais = (centavosTotais ~/ 100).toString();
  final centavos = (centavosTotais % 100).toString().padLeft(2, '0');

  final buffer = StringBuffer();
  for (var i = 0; i < reais.length; i++) {
    if (i > 0 && (reais.length - i) % 3 == 0) buffer.write('.');
    buffer.write(reais[i]);
  }

  return '${valor < 0 ? '-' : ''}R\$ $buffer,$centavos';
}

/// Formata data e hora: "13/11/2026 às 14:05".
String formatarDataHora(DateTime data) {
  String dois(int n) => n.toString().padLeft(2, '0');
  return '${dois(data.day)}/${dois(data.month)}/${data.year} às '
      '${dois(data.hour)}:${dois(data.minute)}';
}

/// Tira o prefixo "Exception: " das mensagens de erro para exibir ao usuário.
String mensagemDeErro(Object erro) {
  return erro.toString().replaceFirst('Exception: ', '');
}
