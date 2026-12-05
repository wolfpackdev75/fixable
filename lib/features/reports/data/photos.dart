import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';

const jpegPrefix = 'data:image/jpeg;base64,';
String compressPhoto(Uint8List bytes) {
  final decoder = img.findDecoderForData(bytes);
  final info = decoder?.startDecode(bytes);
  if (info == null || info.width * info.height > 48000000)
    throw const FormatException('Use a JPEG or PNG photo under 48 megapixels.');
  final decoded = decoder!.decodeFrame(0);
  if (decoded == null)
    throw const FormatException('Unable to read this photo.');
  var photo = img.bakeOrientation(decoded);
  if (photo.width > 1600 || photo.height > 1600) {
    photo = photo.width >= photo.height
        ? img.copyResize(photo, width: 1600)
        : img.copyResize(photo, height: 1600);
  }
  photo.exif.clear();
  final result = img.encodeJpg(photo, quality: 80);
  if (result.length > 2 * 1024 * 1024)
    throw const FormatException('Choose a smaller image.');
  return jpegPrefix + base64Encode(result);
}

typedef PhotoLoader =
    Future<List<String>> Function(ImageSource source, int remaining);
Future<List<String>> pickPhotos(ImageSource source, int remaining) async {
  final picker = ImagePicker();
  final List<XFile> files;
  if (source == ImageSource.camera || remaining == 1) {
    final file = await picker.pickImage(source: source);
    files = [if (file != null) file];
  } else {
    files = await picker.pickMultiImage(limit: remaining);
  }
  if (files.length > remaining)
    throw FormatException('Choose at most $remaining more photos.');
  final results = <String>[];
  for (final file in files) {
    if (await file.length() > 24 * 1024 * 1024)
      throw const FormatException('Choose an image smaller than 24 MB.');
    results.add(await compute(compressPhoto, await file.readAsBytes()));
  }
  return results;
}
