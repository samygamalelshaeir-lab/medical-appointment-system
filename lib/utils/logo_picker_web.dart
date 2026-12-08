import 'dart:async';
import 'dart:html' as html;
import 'dart:typed_data';

/// Opens the browser's file picker and returns the bytes of the chosen image.
///
/// The input stays in the document while the file is read: a browser can
/// ignore a click on an input that is not attached, and an attached input is
/// also what a test can drive.
Future<Uint8List?> pickImageBytes() async {
  final input = html.FileUploadInputElement()..accept = 'image/*';
  input.style.display = 'none';
  html.document.body?.append(input);
  input.click();

  await input.onChange.first;
  final files = input.files;
  if (files == null || files.isEmpty) {
    input.remove();
    return null;
  }

  final reader = html.FileReader();
  final completer = Completer<Uint8List?>();
  reader.onLoadEnd.listen((_) {
    final result = reader.result;
    input.remove();
    if (result is ByteBuffer) {
      completer.complete(result.asUint8List());
    } else if (result is List<int>) {
      completer.complete(Uint8List.fromList(result));
    } else {
      completer.complete(null);
    }
  });
  reader.readAsArrayBuffer(files.first);
  return completer.future;
}
