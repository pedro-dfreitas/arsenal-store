import 'dart:convert';
import 'package:image_picker/image_picker.dart';
import 'package:image/image.dart' as img;

class ImagemService {
  final _picker = ImagePicker();

  /// Abre o seletor de arquivos do dispositivo, e se uma imagem for
  /// escolhida, MANIPULA ela antes de devolver:
  /// - redimensiona mantendo a proporção, limitando o maior lado a
  ///   [ladoMaximo] pixels (evita imagens gigantes);
  /// - recomprime como JPEG com [qualidade] (0-100), reduzindo o
  ///   tamanho do arquivo.
  ///
  /// Retorna a imagem já processada como uma string base64 (pronta
  /// para salvar num campo de texto do Firestore), ou null se o
  /// usuário cancelar a seleção.
  Future<String?> selecionarEProcessarImagem({
    int ladoMaximo = 600,
    int qualidade = 70,
  }) async {
    final XFile? arquivo = await _picker.pickImage(source: ImageSource.gallery);
    if (arquivo == null) return null;

    final bytesOriginais = await arquivo.readAsBytes();
    final imagemDecodificada = img.decodeImage(bytesOriginais);
    if (imagemDecodificada == null) return null;

    final maiorLado = imagemDecodificada.width >= imagemDecodificada.height
        ? imagemDecodificada.width
        : imagemDecodificada.height;

    final img.Image imagemRedimensionada = maiorLado > ladoMaximo
        ? img.copyResize(
            imagemDecodificada,
            width: imagemDecodificada.width >= imagemDecodificada.height ? ladoMaximo : null,
            height: imagemDecodificada.height > imagemDecodificada.width ? ladoMaximo : null,
          )
        : imagemDecodificada;

    final bytesProcessados = img.encodeJpg(imagemRedimensionada, quality: qualidade);
    return base64Encode(bytesProcessados);
  }
}
