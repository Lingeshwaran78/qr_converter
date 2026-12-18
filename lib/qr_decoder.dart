import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:zxing2/qrcode.dart';

/// Decodes a QR code from an image file's bytes. Throws if none is found.
String decodeQrFromImage(Uint8List bytes) {
  var image = img.decodeImage(bytes);
  if (image == null) throw 'Unsupported image format';
  if (image.width > 1400) image = img.copyResize(image, width: 1400);

  final pixels = image.convert(numChannels: 4).getBytes(order: img.ChannelOrder.abgr).buffer.asInt32List();

  final source = RGBLuminanceSource(image.width, image.height, pixels);
  final bitmap = BinaryBitmap(HybridBinarizer(source));
  final hints = DecodeHints()..put(DecodeHintType.tryHarder);
  return QRCodeReader().decode(bitmap, hints: hints).text;
}
