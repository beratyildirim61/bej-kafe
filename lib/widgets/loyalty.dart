import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../theme.dart';

/// "Her 5 çekirdeğe 1 orta boy kahve hediye" kampanya kartı.
class LoyaltyCard extends StatelessWidget {
  const LoyaltyCard({super.key, this.onBrowse});

  /// "Kahve seç" düğmesi (verilmezse düğme gösterilmez).
  final VoidCallback? onBrowse;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = AppScope.of(context);
    final brand = state.currentBrand;
    final beans = state.beans;
    final free = state.freeCoffees;
    const total = AppState.beansPerReward;
    final left = total - beans;

    return LayoutBuilder(
      builder: (context, c) {
        final narrow = c.maxWidth < 420;
        final slotSize = narrow ? 44.0 : 54.0;
        return Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [brand.cardGradientStart, brand.cardGradientEnd],
            ),
            borderRadius: BorderRadius.circular((brand.radius + 8).clamp(14, 30)),
          ),
          padding: EdgeInsets.symmetric(
            horizontal: narrow ? 16 : 22,
            vertical: narrow ? 14 : 16,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: brand.accent,
                      borderRadius: BorderRadius.circular(7),
                    ),
                    child: Text(
                      brand.loyaltyBadge,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.1,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      brand.loyaltyTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Semantics(
                label: '$total çekirdekten $beans tanesi toplandı',
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (var i = 0; i < total; i++)
                      SizedBox(
                        width: slotSize,
                        height: slotSize,
                        child: _BeanSlot(filled: i < beans),
                      ),
                    SizedBox(
                      width: slotSize,
                      height: slotSize,
                      child: _GiftSlot(ready: free > 0),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      free > 0
                          ? free == 1
                                ? 'Hediye kahven hazır! Sepette kullanabilirsin.'
                                : '$free hediye kahven hazır! Sepette kullanabilirsin.'
                          : '$beans/$total çekirdek · $left kahve daha, hediye senin.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: free > 0
                            ? const Color(0xFFFFD54F)
                            : Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (onBrowse != null) ...[
                    const SizedBox(width: 12),
                    FilledButton(
                      onPressed: onBrowse,
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: Brand.ink,
                        minimumSize: const Size(0, 36),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(brand.loyaltyAction),
                    ),
                  ],
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _BeanSlot extends StatelessWidget {
  const _BeanSlot({required this.filled});
  final bool filled;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: filled ? Brand.red : Colors.white.withValues(alpha: 0.08),
      border: Border.all(
        color: filled ? Brand.red : Colors.white.withValues(alpha: 0.25),
        width: 1.5,
      ),
    ),
    child: Padding(
      padding: const EdgeInsets.all(9),
      child: CustomPaint(
        painter: BeanPainter(
          color: filled ? Colors.white : Colors.white.withValues(alpha: 0.3),
        ),
      ),
    ),
  );
}

class _GiftSlot extends StatelessWidget {
  const _GiftSlot({required this.ready});
  final bool ready;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: ready ? const Color(0xFFFFD54F) : Colors.white,
    ),
    child: FittedBox(
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Icon(
          ready ? Icons.redeem_rounded : Icons.local_cafe_rounded,
          color: Brand.ink,
        ),
      ),
    ),
  );
}

/// Kahve çekirdeği çizimi: oval gövde ve ortasından geçen S kıvrımı.
class BeanPainter extends CustomPainter {
  const BeanPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    canvas.save();
    canvas.translate(w / 2, h / 2);
    canvas.rotate(-0.6);
    final body = Rect.fromCenter(
      center: Offset.zero,
      width: w * 0.62,
      height: h * 0.92,
    );
    canvas.drawOval(body, Paint()..color = color);
    final crease = Path()
      ..moveTo(0, -h * 0.42)
      ..cubicTo(-w * 0.16, -h * 0.15, w * 0.16, h * 0.15, 0, h * 0.42);
    canvas.drawPath(
      crease,
      Paint()
        ..color = Brand.ink.withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.07
        ..strokeCap = StrokeCap.round,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(BeanPainter old) => old.color != color;
}
