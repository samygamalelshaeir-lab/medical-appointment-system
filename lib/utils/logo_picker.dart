import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'logo_picker_stub.dart' if (dart.library.html) 'logo_picker_web.dart'
    as platform;

/// Asks for an image file and returns it as a small base64 PNG.
///
/// The image is scaled down before it is stored: a clinic logo only ever
/// shows at a few dozen pixels, and a small document keeps the clinic record
/// cheap to read on the patient's phone.
Future<String?> pickClinicLogo() async {
  final bytes = await platform.pickImageBytes();
  if (bytes == null) return null;
  return _toSmallPngBase64(bytes);
}

Future<String?> _toSmallPngBase64(Uint8List bytes) async {
  const maxSide = 256;
  var image = (await (await ui.instantiateImageCodec(bytes)).getNextFrame())
      .image;

  final longest = image.width > image.height ? image.width : image.height;
  if (longest > maxSide) {
    final ratio = maxSide / longest;
    final targetWidth = (image.width * ratio).round();
    final targetHeight = (image.height * ratio).round();
    image = (await (await ui.instantiateImageCodec(
      bytes,
      targetWidth: targetWidth < 1 ? 1 : targetWidth,
      targetHeight: targetHeight < 1 ? 1 : targetHeight,
    ))
            .getNextFrame())
        .image;
  }

  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  if (data == null) return null;
  return base64Encode(data.buffer.asUint8List());
}
