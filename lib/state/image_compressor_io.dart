import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

Future<Uint8List?> compressImageBytes(
  Uint8List input, {
  required int targetBytes,
  required int maxSide,
}) => compute(
  _compressSync,
  (input, targetBytes, maxSide),
);

Uint8List? _compressSync((Uint8List, int, int) args) {
  final (input, targetBytes, maxSide) = args;
  final decoded = img.decodeImage(input);
  if (decoded == null) return null;

  final oriented = img.bakeOrientation(decoded);
  Uint8List? best;

  final steps = <(int, List<int>)>[
    (maxSide, const [82, 72, 62, 52]),
    (math.min(maxSide, 800), const [72, 60, 50]),
    (math.min(maxSide, 640), const [60, 50]),
  ];

  var prevSide = -1;
  for (final (side, qualities) in steps) {
    if (side == prevSide) continue;
    prevSide = side;

    final longest = math.max(oriented.width, oriented.height);
    final resized = longest > side
        ? img.copyResize(
            oriented,
            width: oriented.width >= oriented.height ? side : null,
            height: oriented.height > oriented.width ? side : null,
            interpolation: img.Interpolation.average,
          )
        : oriented;

    for (final q in qualities) {
      final encoded = Uint8List.fromList(img.encodeJpg(resized, quality: q));
      if (best == null || encoded.length < best.length) {
        best = encoded;
      }
      if (encoded.length <= targetBytes) {
        return encoded;
      }
    }
  }
  return best;
}
