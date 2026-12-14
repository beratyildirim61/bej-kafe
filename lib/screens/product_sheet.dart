import 'package:flutter/material.dart';

import '../data/menu.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Telefonda alttan açılan panel, tablet/masaüstünde ortada pencere olarak
/// ürün detayını gösterir.
Future<void> showProductSheet(BuildContext context, Product product) {
  final wide = MediaQuery.sizeOf(context).width >= Breakpoints.tablet;
  if (wide) {
    return showDialog<void>(
      context: context,
      builder: (_) => Dialog(
        clipBehavior: Clip.antiAlias,
        insetPadding: const EdgeInsets.all(24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520, maxHeight: 760),
          child: _ProductDetail(product: product),
        ),
      ),
    );
  }
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (_) => ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.92,
      ),
      child: _ProductDetail(product: product),
    ),
  );
}

class _ProductDetail extends StatefulWidget {
  const _ProductDetail({required this.product});
  final Product product;

  @override
  State<_ProductDetail> createState() => _ProductDetailState();
}

class _ProductDetailState extends State<_ProductDetail> {
  late SizeOption _selectedSize;
  Extra _milk = milkOptions.first;
  final Set<String> _extras = {};
  int _qty = 1;

  Product get p => widget.product;
  bool get _custom => p.category.customizable;
  List<SizeOption> get _sizes => p.availableSizes;
  bool get _hasSize => _sizes.length > 1;

  @override
  void initState() {
    super.initState();
    final sizes = p.availableSizes;
    _selectedSize =
        sizes.where((s) => s.name == 'Orta boy').firstOrNull ?? sizes.first;
  }

  DrinkSize _drinkSizeFor(SizeOption s) => switch (s.name) {
    'Küçük boy' => DrinkSize.small,
    'Büyük boy' => DrinkSize.large,
    _ => DrinkSize.normal,
  };

  CartLine _line() => CartLine(
    product: p,
    size: _drinkSizeFor(_selectedSize),
    selectedSize: _selectedSize,
    milk: _custom ? _milk : null,
    extras: _extras,
    quantity: _qty,
  );

  void _add() {
    final state = AppScope.read(context);
    state.addToCart(_line());
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('$_qty × ${p.name} sepete eklendi'),
          duration: const Duration(seconds: 2),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final state = AppScope.of(context);
    final fav = state.isFavorite(p);
    final line = _line();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: double.infinity,
                  height: 220,
                  child: MenuImage.product(p, radius: 22),
                ),
                const SizedBox(height: 18),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(p.name, style: theme.textTheme.headlineSmall),
                          const SizedBox(height: 4),
                          Text(
                            p.category.tagline,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton.filledTonal(
                      tooltip: fav ? 'Favorilerden çıkar' : 'Favorilere ekle',
                      onPressed: () => state.toggleFavorite(p),
                      icon: Icon(
                        fav
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        color: fav ? Brand.red : null,
                      ),
                    ),
                  ],
                ),
                if (_hasSize) ...[
                  _SectionTitle('Boy'),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final s in _sizes)
                        ChoiceChip(
                          label: Text('${s.name} · ${formatPrice(s.price)}'),
                          selected: _selectedSize.name == s.name,
                          onSelected: (_) => setState(() => _selectedSize = s),
                        ),
                    ],
                  ),
                ],
                if (_custom) ...[
                  _SectionTitle('Süt'),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final m in milkOptions)
                        ChoiceChip(
                          label: Text(
                            m.price > 0
                                ? '${m.name} · +${formatPrice(m.price)}'
                                : m.name,
                          ),
                          selected: _milk.id == m.id,
                          onSelected: (_) => setState(() => _milk = m),
                        ),
                    ],
                  ),
                ],
                if (p.options.isNotEmpty) ...[
                  _SectionTitle('Ekstralar'),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final x in p.options)
                        FilterChip(
                          label: Text(
                            x.price > 0
                                ? '${x.name} · +${formatPrice(x.price)}'
                                : x.name,
                          ),
                          selected: _extras.contains(x.id),
                          onSelected: (v) => setState(
                            () => v ? _extras.add(x.id) : _extras.remove(x.id),
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
        // Sabit alt bar: adet + sepete ekle
        DecoratedBox(
          decoration: BoxDecoration(
            color: scheme.surfaceContainerLowest,
            border: Border(top: BorderSide(color: scheme.outlineVariant)),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
              child: Row(
                children: [
                  QuantityStepper(
                    value: _qty,
                    onChanged: (v) => setState(() => _qty = v),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: _add,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text('Sepete ekle · ${formatPrice(line.total)}'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 22, bottom: 10),
    child: Text(text, style: Theme.of(context).textTheme.titleMedium),
  );
}
