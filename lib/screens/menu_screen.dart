import 'package:flutter/material.dart';

import '../data/menu.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';

class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key, required this.selected, required this.onSelect});

  final String selected;
  final ValueChanged<String> onSelect;

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  final _search = TextEditingController();
  final _chips = ScrollController();
  final _list = ScrollController();
  final _chipKeys = <String, GlobalKey>{};

  GlobalKey _keyFor(String id) => _chipKeys.putIfAbsent(id, GlobalKey.new);

  @override
  void didUpdateWidget(MenuScreen old) {
    super.didUpdateWidget(old);
    if (old.selected != widget.selected) _revealSelected();
  }

  @override
  void initState() {
    super.initState();
    _revealSelected();
  }

  void _revealSelected() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _chipKeys[widget.selected]?.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          alignment: 0.5,
          duration: const Duration(milliseconds: 250),
        );
      }
      if (_list.hasClients) _list.jumpTo(0);
    });
  }

  @override
  void dispose() {
    _search.dispose();
    _chips.dispose();
    _list.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final state = AppScope.of(context);
    final brand = state.currentBrand;
    final variant = brand.layoutVariant;
    final query = _search.text.trim();
    final category = categoryById(widget.selected);
    final all = state.allProducts;
    final items = query.isEmpty
        ? productsIn(category.id, all)
        : searchProducts(query, all);

    // Varyant 2, 5, 8, 9: Sol dikey kategori kenar çubuğu + sağ ürün listesi
    final useLeftSidebar =
        variant == 2 || variant == 5 || variant == 8 || variant == 9;
    // Varyant 0, 3, 6: Kart grid görünümü; 1, 4, 7: Tek sütun detaylı liste
    final useCardGrid = variant == 0 || variant == 3 || variant == 6;

    return SafeArea(
      bottom: false,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth
              .clamp(0, Breakpoints.contentMax)
              .toDouble();
          final g = PageBody.gutter(width);

          if (useLeftSidebar && query.isEmpty) {
            return PageBody(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(g, 16, g, 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Menü',
                            style: theme.textTheme.headlineMedium,
                          ),
                        ),
                        SizedBox(
                          width: width >= Breakpoints.tablet ? 300 : 190,
                          child: _searchField(),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 96,
                          child: ListView.builder(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            itemCount: categories.length,
                            itemBuilder: (_, i) {
                              final c = categories[i];
                              final sel = c.id == category.id;
                              return InkWell(
                                onTap: () => widget.onSelect(c.id),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 180),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 14,
                                  ),
                                  decoration: BoxDecoration(
                                    color: sel
                                        ? brand.accent.withValues(alpha: 0.12)
                                        : Colors.transparent,
                                    border: Border(
                                      left: BorderSide(
                                        color: sel
                                            ? brand.accent
                                            : Colors.transparent,
                                        width: 3.5,
                                      ),
                                    ),
                                  ),
                                  child: Column(
                                    children: [
                                      Icon(
                                        c.icon,
                                        size: 22,
                                        color: sel
                                            ? brand.accent
                                            : scheme.onSurfaceVariant,
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        c.name,
                                        textAlign: TextAlign.center,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                              fontWeight: sel
                                                  ? FontWeight.w800
                                                  : FontWeight.w500,
                                              color: sel
                                                  ? scheme.onSurface
                                                  : scheme.onSurfaceVariant,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        VerticalDivider(width: 1, color: scheme.outlineVariant),
                        Expanded(
                          child: ListView.separated(
                            controller: _list,
                            padding: const EdgeInsets.fromLTRB(12, 12, 12, 28),
                            itemCount: items.length + 1,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 10),
                            itemBuilder: (_, i) {
                              if (i == 0) {
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 4),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        category.name,
                                        style: theme.textTheme.titleMedium
                                            ?.copyWith(
                                              fontWeight: FontWeight.w800,
                                            ),
                                      ),
                                      Text(
                                        category.tagline,
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                              color: scheme.onSurfaceVariant,
                                            ),
                                      ),
                                    ],
                                  ),
                                );
                              }
                              return ProductTile(product: items[i - 1]);
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }

          final cols = useCardGrid
              ? gridColumns(width - g * 2, minTile: 168)
              : ((width - g * 2) / 360).floor().clamp(1, 2);

          return PageBody(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(g, 16, g, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Menü',
                          style: theme.textTheme.headlineMedium,
                        ),
                      ),
                      if (width >= Breakpoints.tablet)
                        SizedBox(width: 320, child: _searchField()),
                    ],
                  ),
                ),
                if (width < Breakpoints.tablet)
                  Padding(
                    padding: EdgeInsets.fromLTRB(g, 0, g, 12),
                    child: _searchField(),
                  ),
                if (query.isEmpty)
                  SizedBox(
                    height: 44,
                    child: ListView.separated(
                      controller: _chips,
                      padding: EdgeInsets.symmetric(horizontal: g),
                      scrollDirection: Axis.horizontal,
                      itemCount: categories.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (_, i) {
                        final c = categories[i];
                        final sel = c.id == widget.selected;
                        return ChoiceChip(
                          key: _keyFor(c.id),
                          avatar: Icon(
                            c.icon,
                            size: 18,
                            color: sel
                                ? theme.colorScheme.onPrimary
                                : theme.colorScheme.onSurfaceVariant,
                          ),
                          label: Text(c.name),
                          selected: sel,
                          onSelected: (_) => widget.onSelect(c.id),
                        );
                      },
                    ),
                  ),
                Padding(
                  padding: EdgeInsets.fromLTRB(g, 14, g, 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          query.isEmpty
                              ? category.tagline
                              : items.isEmpty
                              ? 'Sonuç bulunamadı'
                              : '${items.length} sonuç bulundu',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      if (query.isEmpty)
                        Text(
                          '${items.length} ürün',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: items.isEmpty
                      ? EmptyState(
                          icon: Icons.search_off_rounded,
                          title: 'Eşleşen ürün yok',
                          message: 'Başka bir kelimeyle aramayı dene.',
                          action: FilledButton.tonal(
                            onPressed: () => setState(() => _search.clear()),
                            child: const Text('Aramayı temizle'),
                          ),
                        )
                      : GridView.builder(
                          controller: _list,
                          padding: EdgeInsets.fromLTRB(g, 0, g, 28),
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: cols,
                                mainAxisExtent: useCardGrid ? 248 : 112,
                                crossAxisSpacing: 12,
                                mainAxisSpacing: 12,
                              ),
                          itemCount: items.length,
                          itemBuilder: (_, i) => useCardGrid
                              ? ProductCard(product: items[i])
                              : ProductTile(
                                  product: items[i],
                                  showCategory: query.isNotEmpty,
                                ),
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _searchField() => TextField(
    controller: _search,
    onChanged: (_) => setState(() {}),
    textInputAction: TextInputAction.search,
    maxLength: 60,
    decoration: InputDecoration(
      counterText: '',
      hintText: 'Menüde ara…',
      prefixIcon: const Icon(Icons.search_rounded),
      suffixIcon: _search.text.isEmpty
          ? null
          : IconButton(
              tooltip: 'Aramayı temizle',
              icon: const Icon(Icons.close_rounded),
              onPressed: () => setState(() => _search.clear()),
            ),
    ),
  );
}
