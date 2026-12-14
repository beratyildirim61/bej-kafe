import 'dart:typed_data';

import 'image_compressor_io.dart'
    if (dart.library.js_interop) 'image_compressor_web.dart' as impl;

/// Yüklenen menü/kategori görsellerini kaliteyi koruyarak otomatik olarak
/// küçültür (ör. 3–4 MB → ~100–180 KB).
///
/// Web'de tarayıcının donanım hızlandırmalı Canvas + WebP/JPEG kodlayıcısını,
/// mobil ve masaüstünde arka plan isolate'inde `package:image` kullanır.
Future<Uint8List> compressMenuImage(
  Uint8List input, {
  int targetBytes = 180 * 1024,
  int maxSide = 1024,
}) async {
  if (input.isEmpty) return input;
  try {
    final result = await impl.compressImageBytes(
      input,
      targetBytes: targetBytes,
      maxSide: maxSide,
    );
    if (result == null || result.isEmpty) return input;
    // Zaten hedef boyutun altındaysa ve sıkıştırma daha büyük ürettiyse orijinali koru.
    if (input.length <= targetBytes && result.length >= input.length) {
      return input;
    }
    return result;
  } on Object {
    return input;
  }
}

/// Bayt boyutunu okunabilir biçimde yazar (ör. "3.4 MB", "124 KB").
String formatByteSize(int bytes) {
  if (bytes >= 1024 * 1024) {
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
  return '${(bytes / 1024).round()} KB';
}
