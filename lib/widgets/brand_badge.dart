import 'package:flutter/material.dart';

import '../data/cafe_themes.dart';
import '../state/app_state.dart';

/// Aktif kafe markasının ikon + monogram rozeti.
class BrandBadge extends StatelessWidget {
  const BrandBadge({
    super.key,
    this.brand,
    this.size = 40,
    this.showName = false,
  });

  final CafeBrand? brand;
  final double size;
  final bool showName;

  @override
  Widget build(BuildContext context) {
    final b = brand ?? AppScope.of(context).currentBrand;
    final theme = Theme.of(context);
    final radius = (b.radius * 0.65).clamp(6.0, 16.0);
    final isDark = theme.brightness == Brightness.dark;
    final hasLogo = b.logoAsset != null;
    final badge = Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      padding: hasLogo ? EdgeInsets.all(size * 0.06) : EdgeInsets.zero,
      decoration: BoxDecoration(
        color: hasLogo
            ? (isDark ? const Color(0xFF1E241B) : const Color(0xFFFFFDF9))
            : null,
        gradient: hasLogo
            ? null
            : LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [b.cardGradientStart, b.cardGradientEnd],
              ),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: hasLogo
              ? (isDark ? b.darkAccent : b.accent).withValues(alpha: 0.35)
              : b.accent.withValues(alpha: 0.4),
          width: 1.2,
        ),
      ),
      alignment: Alignment.center,
      child: hasLogo
          ? Image.asset(
              b.logoAsset!,
              width: size,
              height: size,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) =>
                  Icon(b.icon, size: size * 0.52, color: b.accent),
            )
          : Icon(b.icon, size: size * 0.52, color: Colors.white),
    );

    if (!showName) return badge;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        badge,
        const SizedBox(width: 10),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                b.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                ),
              ),
              Text(
                b.concept,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
