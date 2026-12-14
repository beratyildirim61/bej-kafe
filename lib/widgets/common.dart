import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../data/menu.dart';
import '../screens/product_sheet.dart';
import '../state/app_state.dart';
import '../theme.dart';

/// Ürün/kategori görseli: admin resim yüklediyse o resim, yoksa kategori
/// ikonlu degrade kutu. Ürünün resmi yoksa kategorisinin resmi kullanılır.
class MenuImage extends StatelessWidget {
  const MenuImage({
    super.key,
    required this.icon,
    this.radius = 18,
    this.product,
    this.categoryId,
    this.bytes,
  });

  MenuImage.product(Product p, {Key? key, double radius = 18})
    : this(key: key, icon: p.category.icon, radius: radius, product: p);

  MenuImage.category(Category c, {Key? key, double radius = 18})
    : this(key: key, icon: c.icon, radius: radius, categoryId: c.id);

  final IconData icon;
  final double radius;
  final Product? product;
  final String? categoryId;

  /// Doğrudan gösterilecek resim (ör. admin formunda seçilen).
  final Uint8List? bytes;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final state = context
        .dependOnInheritedWidgetOfExactType<AppScope>()
        ?.notifier;
    final image =
        bytes ??
        switch ((product, categoryId)) {
          (final Product p, _) => state?.productImage(p),
          (_, final String c) => state?.categoryImage(c),
          _ => null,
        };
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: LayoutBuilder(
        builder: (context, c) => Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [scheme.surfaceContainerHigh, scheme.surfaceContainer],
            ),
          ),
          alignment: Alignment.center,
          child: image != null
              ? Image.memory(
                  image,
                  width: c.maxWidth,
                  height: c.maxHeight,
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                  cacheWidth: c.maxWidth.isFinite
                      ? (c.maxWidth * MediaQuery.devicePixelRatioOf(context))
                            .round()
                      : null,
                  errorBuilder: (_, _, _) => _icon(c, scheme),
                )
              : _icon(c, scheme),
        ),
      ),
    );
  }

  Widget _icon(BoxConstraints c, ColorScheme scheme) => Icon(
    icon,
    size: (c.biggest.shortestSide * 0.42).clamp(18, 72),
    color: scheme.onSurfaceVariant,
  );
}

class ProductCard extends StatelessWidget {
  const ProductCard({super.key, required this.product});
  final Product product;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final state = AppScope.of(context);
    final fav = state.isFavorite(product);

    return Material(
      color: scheme.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => showProductSheet(context, product),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: MenuImage.product(product, radius: 16),
                    ),
                    Positioned(
                      top: 6,
                      right: 6,
                      child: _RoundIconButton(
                        icon: fav
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        color: fav ? Brand.red : Brand.ink,
                        tooltip: fav ? 'Favorilerden çıkar' : 'Favorilere ekle',
                        onTap: () => state.toggleFavorite(product),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  product.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    height: 1.25,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  product.category.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      formatPrice(product.price),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  _AddButton(product: product),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Ürün satırı (liste görünümü).
class ProductTile extends StatelessWidget {
  const ProductTile({
    super.key,
    required this.product,
    this.showCategory = false,
  });
  final Product product;
  final bool showCategory;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final price = product.largePrice != null
        ? '${formatPrice(product.price)} · B ${formatPrice(product.largePrice!)}'
        : formatPrice(product.price);

    return Material(
      color: scheme.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => showProductSheet(context, product),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              SizedBox(
                width: 72,
                height: 72,
                child: MenuImage.product(product, radius: 14),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (showCategory) ...[
                      const SizedBox(height: 2),
                      Text(
                        product.category.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Text(
                      price,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _AddButton(product: product),
            ],
          ),
        ),
      ),
    );
  }
}

class _AddButton extends StatelessWidget {
  const _AddButton({required this.product});
  final Product product;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Tooltip(
      message: '${product.name} ekle',
      child: Material(
        color: scheme.primary,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () => showProductSheet(context, product),
          child: SizedBox(
            width: 40,
            height: 40,
            child: Icon(Icons.add_rounded, color: scheme.onPrimary),
          ),
        ),
      ),
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({
    required this.icon,
    required this.color,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.white.withValues(alpha: 0.92),
        shape: const CircleBorder(),
        elevation: 1,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 36,
            height: 36,
            child: Icon(icon, size: 19, color: color),
          ),
        ),
      ),
    );
  }
}

/// Adet artır/azalt kontrolü.
class QuantityStepper extends StatelessWidget {
  const QuantityStepper({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 1,
    this.max = AppState.maxQuantity,
    this.compact = false,
  });

  final int value;
  final ValueChanged<int> onChanged;
  final int min;
  final int max;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final size = compact ? 34.0 : 44.0;
    Widget btn(IconData icon, String label, VoidCallback? onTap) => Tooltip(
      message: label,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: SizedBox(
          width: size,
          height: size,
          child: Icon(
            icon,
            size: compact ? 18 : 22,
            color: onTap == null
                ? scheme.onSurfaceVariant.withValues(alpha: 0.4)
                : scheme.onSurface,
          ),
        ),
      ),
    );

    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          btn(
            value <= 1 && min == 0
                ? Icons.delete_outline_rounded
                : Icons.remove_rounded,
            'Azalt',
            value > min ? () => onChanged(value - 1) : null,
          ),
          SizedBox(
            width: compact ? 24 : 32,
            child: Text(
              '$value',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: compact ? 14 : 16,
              ),
            ),
          ),
          btn(
            Icons.add_rounded,
            'Artır',
            value < max ? () => onChanged(value + 1) : null,
          ),
        ],
      ),
    );
  }
}

/// Sayfa içeriğini geniş ekranda ortalar ve yatay boşluğu ekrana göre ayarlar.
class PageBody extends StatelessWidget {
  const PageBody({super.key, required this.child});
  final Widget child;

  static double gutter(double width) =>
      width < Breakpoints.tablet ? 16 : (width < Breakpoints.desktop ? 24 : 32);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) => Align(
        alignment: Alignment.topCenter,
        child: SizedBox(
          width: c.maxWidth < Breakpoints.contentMax
              ? c.maxWidth
              : Breakpoints.contentMax,
          child: child,
        ),
      ),
    );
  }
}

/// Izgara sütun sayısını genişliğe göre hesaplar.
int gridColumns(double width, {double minTile = 170}) =>
    (width / minTile).floor().clamp(2, 6);

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainer,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  size: 40,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                title,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              if (action != null) ...[const SizedBox(height: 20), action!],
            ],
          ),
        ),
      ),
    );
  }
}
