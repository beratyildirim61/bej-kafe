import 'dart:async';
import 'dart:js_interop';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:web/web.dart' as web;

Future<Uint8List?> compressImageBytes(
  Uint8List input, {
  required int targetBytes,
  required int maxSide,
}) async {
  final blob = web.Blob(<JSAny>[input.toJS].toJS);
  final url = web.URL.createObjectURL(blob);
  try {
    final img = await _loadImage(url);
    final srcW = img.naturalWidth;
    final srcH = img.naturalHeight;
    if (srcW <= 0 || srcH <= 0) return null;

    Uint8List? best;

    // Boyut ve kalite kademeleri: önce yüksek kalite, hedefi aşarsa kademeli düşür.
    final steps = <(int, List<double>)>[
      (maxSide, const [0.82, 0.72, 0.62, 0.52]),
      (math.min(maxSide, 800), const [0.72, 0.60, 0.50]),
      (math.min(maxSide, 640), const [0.60, 0.50]),
    ];

    var prevSide = -1;
    for (final (side, qualities) in steps) {
      if (side == prevSide) continue;
      prevSide = side;

      final (w, h) = _fitSize(srcW, srcH, side);
      final canvas = web.HTMLCanvasElement()
        ..width = w
        ..height = h;
      final ctx = canvas.getContext('2d') as web.CanvasRenderingContext2D?;
      if (ctx == null) return best;

      ctx.imageSmoothingEnabled = true;
      ctx.imageSmoothingQuality = 'high';
      ctx.drawImage(img, 0, 0, w.toDouble(), h.toDouble());

      for (final q in qualities) {
        final encoded = await _encodeCanvas(canvas, q);
        if (encoded == null || encoded.isEmpty) continue;
        if (best == null || encoded.length < best.length) {
          best = encoded;
        }
        if (encoded.length <= targetBytes) {
          return encoded;
        }
      }
    }
    return best;
  } finally {
    web.URL.revokeObjectURL(url);
  }
}

(int, int) _fitSize(int w, int h, int maxSide) {
  final longest = math.max(w, h);
  if (longest <= maxSide) return (w, h);
  final scale = maxSide / longest;
  return (math.max(1, (w * scale).round()), math.max(1, (h * scale).round()));
}

Future<web.HTMLImageElement> _loadImage(String url) {
  final done = Completer<web.HTMLImageElement>();
  final img = web.HTMLImageElement();
  img.onload = (web.Event _) {
    if (!done.isCompleted) done.complete(img);
  }.toJS;
  img.onerror = (web.Event _) {
    if (!done.isCompleted) done.completeError('Resim yüklenemedi');
  }.toJS;
  img.src = url;
  return done.future;
}

Future<Uint8List?> _encodeCanvas(
  web.HTMLCanvasElement canvas,
  double quality,
) async {
  // Önce WebP dene (aynı kalitede JPEG'den %30–50 daha küçük); desteklenmezse JPEG.
  final webp = await _canvasToBytes(canvas, 'image/webp', quality);
  if (webp != null && _isWebp(webp)) return webp;
  return _canvasToBytes(canvas, 'image/jpeg', quality);
}

bool _isWebp(Uint8List b) =>
    b.length > 12 &&
    b[0] == 0x52 &&
    b[1] == 0x49 &&
    b[2] == 0x46 &&
    b[3] == 0x46 &&
    b[8] == 0x57 &&
    b[9] == 0x45 &&
    b[10] == 0x42 &&
    b[11] == 0x50;

Future<Uint8List?> _canvasToBytes(
  web.HTMLCanvasElement canvas,
  String mimeType,
  double quality,
) async {
  final blobDone = Completer<web.Blob?>();
  canvas.toBlob(
    (web.Blob? blob) {
      if (!blobDone.isCompleted) blobDone.complete(blob);
    }.toJS,
    mimeType,
    quality.toJS,
  );
  final blob = await blobDone.future;
  if (blob == null) return null;
  final buf = await blob.arrayBuffer().toDart;
  return buf.toDart.asUint8List();
}
