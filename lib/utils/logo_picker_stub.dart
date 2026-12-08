import 'dart:typed_data';

/// Platforms without a file picker cannot choose a logo.
Future<Uint8List?> pickImageBytes() async => null;
