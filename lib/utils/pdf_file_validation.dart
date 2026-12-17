import 'dart:typed_data';

const maxDigitalBookPdfBytes = 20 * 1024 * 1024;

bool hasPdfSignature(Uint8List bytes) {
  final headerEnd = bytes.length < 1024 ? bytes.length : 1024;
  for (var start = 0; start <= headerEnd - 5; start++) {
    if (bytes[start] == 0x25 &&
        bytes[start + 1] == 0x50 &&
        bytes[start + 2] == 0x44 &&
        bytes[start + 3] == 0x46 &&
        bytes[start + 4] == 0x2D) {
      return true;
    }
  }
  return false;
}
