import 'package:flutter/material.dart';

import '../data/business.dart';
import '../data/cafe_themes.dart';
import '../data/menu.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/brand_badge.dart';
import '../widgets/campaign_carousel.dart';
import '../widgets/common.dart';
import '../widgets/loyalty.dart';
import 'legal_screen.dart';
import 'product_sheet.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.onOpenCategory});
  final ValueChanged<String> onOpenCategory;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _search = TextEditingController();
  String? _quickCategoryId;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  String get _greeting {
    final h = DateTime.now().hour;
    if (h < 6) return 'İyi geceler';
    if (h < 12) return 'Günaydın';
    if (h < 18) return 'İyi günler';
    return 'İyi akşamlar';
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final brand = state.currentBrand;
    final query = _search.text;
    final results = searchProducts(query, state.allProducts);
    final popular = state.allProducts.where((p) => p.popular).toList();
    final featured = popular.isEmpty ? state.allProducts.take(6).toList() : popular;

    return SafeArea(
      bottom: false,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth
              .clamp(0, Breakpoints.contentMax)
              .toDouble();
          final g = PageBody.gutter(width);
          final cols = gridColumns(width - g * 2, minTile: 175);

          return PageBody(
            child: CustomScrollView(
              slivers: [
                if (query.trim().isNotEmpty) ...[
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(g, 14, g, 0),
                    sliver: SliverList.list(
                      children: [
                        _ClassicHeader(greeting: _greeting, brand: brand),
                        const SizedBox(height: 14),
                        _searchBar(brand),
                      ],
                    ),
                  ),
                  _sliverTitle(
                    context,
                    g,
                    results.isEmpty
                        ? 'Sonuç bulunamadı'
                        : '${results.length} sonuç',
                  ),
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(g, 0, g, 32),
                    sliver: SliverGrid.builder(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: ((width - g * 2) / 340).floor().clamp(
                          1,
                          3,
                        ),
                        mainAxisExtent: 112,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                      ),
                      itemCount: results.length,
                      itemBuilder: (_, i) =>
                          ProductTile(product: results[i], showCategory: true),
                    ),
                  ),
                ] else ...[
                  ..._buildVariantSlivers(
                    context: context,
                    brand: brand,
                    state: state,
                    featured: featured,
                    g: g,
                    width: width,
                    cols: cols,
                  ),
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(g, 20, g, 32),
                    sliver: const SliverToBoxAdapter(child: LegalFooter()),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  List<Widget> _buildVariantSlivers({
    required BuildContext context,
    required CafeBrand brand,
    required AppState state,
    required List<Product> featured,
    required double g,
    required double width,
    required int cols,
  }) {
    final all = state.allProducts;
    final activeQuick =
        categories.any((c) => c.id == _quickCategoryId)
        ? _quickCategoryId!
        : categories.first.id;

    switch (brand.layoutVariant) {
      // 1: Hero-First Full-Bleed Gradient Banner -> Search -> Horizontal Carousel -> 2-Col Category Bento -> List
      case 1:
        return [
          SliverPadding(
            padding: EdgeInsets.fromLTRB(g, 12, g, 0),
            sliver: SliverToBoxAdapter(
              child: _GradientHeroBanner(
                brand: brand,
                greeting: _greeting,
                onExplore: () => widget.onOpenCategory(categories.first.id),
              ),
            ),
          ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(g, 16, g, 0),
            sliver: SliverToBoxAdapter(child: _searchBar(brand)),
          ),
          _sliverTitle(context, g, 'Öne Çıkanlar'),
          SliverToBoxAdapter(
            child: _HorizontalFeaturedCarousel(items: featured, g: g),
          ),
          _sliverTitle(context, g, 'Kategoriler'),
          SliverPadding(
            padding: EdgeInsets.symmetric(horizontal: g),
            sliver: _CategoryBentoGrid(
              all: all,
              onOpenCategory: widget.onOpenCategory,
            ),
          ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(g, 20, g, 0),
            sliver: SliverToBoxAdapter(
              child: _CompactLoyaltyStrip(
                brand: brand,
                state: state,
                onTap: () => widget.onOpenCategory(categories.first.id),
              ),
            ),
          ),
        ];

      // 2: Menu-First Live Category Filter -> Wide Product Tiles -> Search -> Loyalty at bottom
      case 2:
        final filtered = productsIn(activeQuick, all);
        return [
          SliverPadding(
            padding: EdgeInsets.fromLTRB(g, 14, g, 12),
            sliver: SliverToBoxAdapter(
              child: _MinimalTopHeader(brand: brand, greeting: _greeting),
            ),
          ),
          SliverToBoxAdapter(
            child: SizedBox(
              height: 44,
              child: ListView.separated(
                padding: EdgeInsets.symmetric(horizontal: g),
                scrollDirection: Axis.horizontal,
                itemCount: categories.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final c = categories[i];
                  final sel = c.id == activeQuick;
                  return ChoiceChip(
                    avatar: Icon(
                      c.icon,
                      size: 16,
                      color: sel
                          ? Theme.of(context).colorScheme.onPrimary
                          : Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                    label: Text(c.name),
                    selected: sel,
                    onSelected: (_) => setState(() => _quickCategoryId = c.id),
                  );
                },
              ),
            ),
          ),
          _sliverTitle(context, g, categoryById(activeQuick).name),
          SliverPadding(
            padding: EdgeInsets.symmetric(horizontal: g),
            sliver: SliverList.separated(
              itemCount: filtered.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (_, i) => ProductTile(product: filtered[i]),
            ),
          ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(g, 20, g, 0),
            sliver: SliverToBoxAdapter(child: _searchBar(brand)),
          ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(g, 16, g, 0),
            sliver: SliverToBoxAdapter(
              child: LoyaltyCard(
                onBrowse: () => widget.onOpenCategory(categories.first.id),
              ),
            ),
          ),
        ];

      // 3: Centered Crest + Asymmetric Bento Spotlight (1 large + 2 side-by-side) -> Chips -> Loyalty -> List
      case 3:
        return [
          SliverPadding(
            padding: EdgeInsets.fromLTRB(g, 14, g, 0),
            sliver: SliverList.list(
              children: [
                _CenteredCrestHeader(brand: brand, greeting: _greeting),
                const SizedBox(height: 16),
                _searchBar(brand),
              ],
            ),
          ),
          _sliverTitle(context, g, 'Şefin Seçkisi'),
          SliverPadding(
            padding: EdgeInsets.symmetric(horizontal: g),
            sliver: SliverToBoxAdapter(
              child: _AsymmetricBentoSpotlight(items: featured),
            ),
          ),
          _sliverTitle(context, g, 'Kategoriler'),
          SliverToBoxAdapter(
            child: _HorizontalCategoryRow(
              g: g,
              onOpenCategory: widget.onOpenCategory,
            ),
          ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(g, 20, g, 0),
            sliver: SliverToBoxAdapter(
              child: LoyaltyCard(
                onBrowse: () => widget.onOpenCategory(categories.first.id),
              ),
            ),
          ),
        ];

      // 4: Minimalist Boutique — Left Editorial Header -> Compact Top Loyalty Strip -> Search -> Text Tabs -> Hairline List
      case 4:
        final tabItems = productsIn(activeQuick, all);
        return [
          SliverPadding(
            padding: EdgeInsets.fromLTRB(g, 16, g, 0),
            sliver: SliverList.list(
              children: [
                _EditorialHeader(brand: brand, greeting: _greeting),
                const SizedBox(height: 14),
                _CompactLoyaltyStrip(
                  brand: brand,
                  state: state,
                  onTap: () => widget.onOpenCategory(categories.first.id),
                ),
                const SizedBox(height: 14),
                _searchBar(brand),
                const SizedBox(height: 18),
              ],
            ),
          ),
          SliverToBoxAdapter(
            child: SizedBox(
              height: 40,
              child: ListView.separated(
                padding: EdgeInsets.symmetric(horizontal: g),
                scrollDirection: Axis.horizontal,
                itemCount: categories.length,
                separatorBuilder: (_, _) => const SizedBox(width: 18),
                itemBuilder: (_, i) {
                  final c = categories[i];
                  final sel = c.id == activeQuick;
                  return InkWell(
                    onTap: () => setState(() => _quickCategoryId = c.id),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          c.name,
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(
                                fontWeight: sel
                                    ? FontWeight.w800
                                    : FontWeight.w500,
                                color: sel
                                    ? Theme.of(context).colorScheme.onSurface
                                    : Theme.of(
                                        context,
                                      ).colorScheme.onSurfaceVariant,
                              ),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          height: 2.5,
                          width: sel ? 28 : 0,
                          color: brand.accent,
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(g, 12, g, 0),
            sliver: SliverList.separated(
              itemCount: tabItems.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (_, i) => _EditorialMenuRow(product: tabItems[i]),
            ),
          ),
        ];

      // 5: Industrial Dashboard — Compact Dark Top Strip -> 2x2 Category Tiles -> Compact Grid -> Loyalty -> Search
      case 5:
        return [
          SliverPadding(
            padding: EdgeInsets.fromLTRB(g, 12, g, 0),
            sliver: SliverToBoxAdapter(
              child: _IndustrialTopStrip(brand: brand),
            ),
          ),
          _sliverTitle(context, g, 'Hızlı Kategoriler'),
          SliverPadding(
            padding: EdgeInsets.symmetric(horizontal: g),
            sliver: _CategoryBentoGrid(
              all: all,
              onOpenCategory: widget.onOpenCategory,
            ),
          ),
          _sliverTitle(context, g, 'Popüler Formüller'),
          SliverPadding(
            padding: EdgeInsets.symmetric(horizontal: g),
            sliver: SliverGrid.builder(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: cols,
                mainAxisExtent: 244,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
              ),
              itemCount: featured.length,
              itemBuilder: (_, i) => ProductCard(product: featured[i]),
            ),
          ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(g, 20, g, 0),
            sliver: SliverList.list(
              children: [
                LoyaltyCard(
                  onBrowse: () => widget.onOpenCategory(categories.first.id),
                ),
                const SizedBox(height: 14),
                _searchBar(brand),
              ],
            ),
          ),
        ];

      // 6: Warm Arched Showcase — Centered Crest -> Pill Search -> Horizontal Large Cards -> Loyalty -> Full-Width Category Banners
      case 6:
        return [
          SliverPadding(
            padding: EdgeInsets.fromLTRB(g, 14, g, 0),
            sliver: SliverList.list(
              children: [
                _CenteredCrestHeader(brand: brand, greeting: _greeting),
                const SizedBox(height: 16),
                _searchBar(brand),
              ],
            ),
          ),
          _sliverTitle(context, g, 'İmza Seçki'),
          SliverToBoxAdapter(
            child: _HorizontalFeaturedCarousel(items: featured, g: g),
          ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(g, 20, g, 0),
            sliver: SliverToBoxAdapter(
              child: LoyaltyCard(
                onBrowse: () => widget.onOpenCategory(categories.first.id),
              ),
            ),
          ),
          _sliverTitle(context, g, 'Tüm Kategoriler'),
          SliverPadding(
            padding: EdgeInsets.symmetric(horizontal: g),
            sliver: SliverList.separated(
              itemCount: categories.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (_, i) => _CategoryBannerTile(
                category: categories[i],
                count: productsIn(categories[i].id, all).length,
                onTap: () => widget.onOpenCategory(categories[i].id),
              ),
            ),
          ),
        ];

      // 7: Curved Colored Top Header containing Greeting + Search -> Bubble Category Pills -> Horizontal Carousel -> Loyalty -> Grid
      case 7:
        return [
          SliverToBoxAdapter(
            child: _CurvedColoredHeader(
              brand: brand,
              greeting: _greeting,
              g: g,
              searchField: _searchBar(brand),
            ),
          ),
          _sliverTitle(context, g, 'Kategoriler'),
          SliverToBoxAdapter(
            child: SizedBox(
              height: 46,
              child: ListView.separated(
                padding: EdgeInsets.symmetric(horizontal: g),
                scrollDirection: Axis.horizontal,
                itemCount: categories.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final c = categories[i];
                  return ActionChip(
                    avatar: Icon(c.icon, size: 18, color: brand.accent),
                    label: Text(c.name),
                    onPressed: () => widget.onOpenCategory(c.id),
                  );
                },
              ),
            ),
          ),
          _sliverTitle(context, g, 'Çok Sevilenler'),
          SliverPadding(
            padding: EdgeInsets.symmetric(horizontal: g),
            sliver: SliverGrid.builder(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: cols,
                mainAxisExtent: 252,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
              ),
              itemCount: featured.length,
              itemBuilder: (_, i) => ProductCard(product: featured[i]),
            ),
          ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(g, 20, g, 0),
            sliver: SliverToBoxAdapter(
              child: LoyaltyCard(
                onBrowse: () => widget.onOpenCategory(categories.first.id),
              ),
            ),
          ),
        ];

      // 8: Cozy Story & Banner Split — Warm Welcome Story Card -> Full-Width Category Banners -> Horizontal Popular -> Loyalty -> Search
      case 8:
        return [
          SliverPadding(
            padding: EdgeInsets.fromLTRB(g, 14, g, 0),
            sliver: SliverList.list(
              children: [
                _StoryWelcomeCard(brand: brand, greeting: _greeting),
                const SizedBox(height: 14),
                _searchBar(brand),
              ],
            ),
          ),
          _sliverTitle(context, g, 'Menü Bölümleri'),
          SliverPadding(
            padding: EdgeInsets.symmetric(horizontal: g),
            sliver: SliverList.separated(
              itemCount: categories.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (_, i) => _CategoryBannerTile(
                category: categories[i],
                count: productsIn(categories[i].id, all).length,
                onTap: () => widget.onOpenCategory(categories[i].id),
              ),
            ),
          ),
          _sliverTitle(context, g, 'Sıcak & Popüler'),
          SliverToBoxAdapter(
            child: _HorizontalFeaturedCarousel(items: featured, g: g),
          ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(g, 20, g, 0),
            sliver: SliverToBoxAdapter(
              child: LoyaltyCard(
                onBrowse: () => widget.onOpenCategory(categories.first.id),
              ),
            ),
          ),
        ];

      // 9: VIP Dark Spotlight Stage at top featuring Brand + Signature Drink Quick-Add -> Search -> Pills -> Loyalty -> Grid
      case 9:
        final signature = featured.first;
        return [
          SliverPadding(
            padding: EdgeInsets.fromLTRB(g, 12, g, 0),
            sliver: SliverToBoxAdapter(
              child: _SpotlightSignatureStage(
                brand: brand,
                greeting: _greeting,
                signature: signature,
              ),
            ),
          ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(g, 16, g, 0),
            sliver: SliverToBoxAdapter(child: _searchBar(brand)),
          ),
          _sliverTitle(context, g, 'Kategoriler'),
          SliverToBoxAdapter(
            child: _HorizontalCategoryRow(
              g: g,
              onOpenCategory: widget.onOpenCategory,
            ),
          ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(g, 16, g, 0),
            sliver: SliverToBoxAdapter(
              child: LoyaltyCard(
                onBrowse: () => widget.onOpenCategory(categories.first.id),
              ),
            ),
          ),
          _sliverTitle(context, g, 'VIP Seçki'),
          SliverPadding(
            padding: EdgeInsets.symmetric(horizontal: g),
            sliver: SliverGrid.builder(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: cols,
                mainAxisExtent: 252,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
              ),
              itemCount: featured.length,
              itemBuilder: (_, i) => ProductCard(product: featured[i]),
            ),
          ),
        ];

      // 0: Editorial Classic (Bej)
      default:
        return [
          SliverPadding(
            padding: EdgeInsets.fromLTRB(g, 12, g, 0),
            sliver: SliverList.list(
              children: [
                _ClassicHeader(greeting: _greeting, brand: brand),
                const SizedBox(height: 18),
                _searchBar(brand),
                const SizedBox(height: 18),
                const CampaignCarousel(),
                const SizedBox(height: 16),
                LoyaltyCard(
                  onBrowse: () => widget.onOpenCategory(categories.first.id),
                ),
                const SizedBox(height: 12),
                const _ServiceInfoCard(),
              ],
            ),
          ),
          _sliverTitle(context, g, 'Kategoriler'),
          SliverToBoxAdapter(
            child: _HorizontalCategoryRow(
              g: g,
              onOpenCategory: widget.onOpenCategory,
            ),
          ),
          _sliverTitle(context, g, 'Çok sevilenler'),
          SliverPadding(
            padding: EdgeInsets.symmetric(horizontal: g),
            sliver: SliverGrid.builder(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: cols,
                mainAxisExtent: 252,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
              ),
              itemCount: featured.length,
              itemBuilder: (_, i) => ProductCard(product: featured[i]),
            ),
          ),
        ];
    }
  }

  Widget _searchBar(CafeBrand brand) => TextField(
    controller: _search,
    onChanged: (_) => setState(() {}),
    textInputAction: TextInputAction.search,
    maxLength: 60,
    decoration: InputDecoration(
      counterText: '',
      hintText: brand.searchHint,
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

  SliverPadding _sliverTitle(BuildContext context, double g, String text) =>
      SliverPadding(
        padding: EdgeInsets.fromLTRB(g, 22, g, 12),
        sliver: SliverToBoxAdapter(
          child: Text(text, style: Theme.of(context).textTheme.titleLarge),
        ),
      );
}

// ---------------------------------------------------------------------------
// Header & Section Components for the 10 Distinct Layout Variants
// ---------------------------------------------------------------------------

class _ClassicHeader extends StatelessWidget {
  const _ClassicHeader({required this.greeting, required this.brand});
  final String greeting;
  final CafeBrand brand;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = AppScope.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Row(
      children: [
        if (MediaQuery.sizeOf(context).width < Breakpoints.desktop) ...[
          BrandBadge(brand: brand, size: 48),
          const SizedBox(width: 12),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$greeting · ${brand.name}',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Bugün ne içiyoruz?',
                style: theme.textTheme.headlineMedium,
                maxLines: 2,
              ),
            ],
          ),
        ),
        Badge(
          isLabelVisible: state.unreadNotificationCount > 0,
          label: Text('${state.unreadNotificationCount}'),
          child: IconButton.filledTonal(
            tooltip: 'Bildirimler',
            onPressed: () => showNotificationsSheet(context),
            icon: const Icon(Icons.notifications_rounded),
          ),
        ),
        const SizedBox(width: 8),
        IconButton.filledTonal(
          tooltip: isDark ? 'Açık temaya geç' : 'Karanlık temaya geç',
          onPressed: () {
            state.themeMode.value = isDark ? ThemeMode.light : ThemeMode.dark;
          },
          icon: Icon(
            isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
          ),
        ),
      ],
    );
  }
}

class _GradientHeroBanner extends StatelessWidget {
  const _GradientHeroBanner({
    required this.brand,
    required this.greeting,
    required this.onExplore,
  });
  final CafeBrand brand;
  final String greeting;
  final VoidCallback onExplore;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [brand.cardGradientStart, brand.cardGradientEnd],
        ),
        borderRadius: BorderRadius.circular((brand.radius + 4).clamp(16, 28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              BrandBadge(brand: brand, size: 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      brand.name,
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      brand.concept,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            '$greeting! ${brand.tagline}.',
            style: theme.textTheme.titleMedium?.copyWith(
              color: Colors.white,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Icon(Icons.schedule_rounded, size: 15, color: brand.darkAccent),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  brand.hours,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.white70,
                  ),
                ),
              ),
              FilledButton(
                onPressed: onExplore,
                style: FilledButton.styleFrom(
                  backgroundColor: brand.accent,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(0, 40),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                ),
                child: const Text('Menüyü Aç'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MinimalTopHeader extends StatelessWidget {
  const _MinimalTopHeader({required this.brand, required this.greeting});
  final CafeBrand brand;
  final String greeting;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(
            brand.name,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w900,
              letterSpacing: -0.6,
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: brand.accent.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            greeting,
            style: theme.textTheme.labelMedium?.copyWith(
              color: brand.accent,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _CenteredCrestHeader extends StatelessWidget {
  const _CenteredCrestHeader({required this.brand, required this.greeting});
  final CafeBrand brand;
  final String greeting;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        BrandBadge(brand: brand, size: 54),
        const SizedBox(height: 10),
        Text(
          brand.name,
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          '$greeting · ${brand.tagline}',
          textAlign: TextAlign.center,
          maxLines: 2,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _EditorialHeader extends StatelessWidget {
  const _EditorialHeader({required this.brand, required this.greeting});
  final CafeBrand brand;
  final String greeting;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          brand.concept.toUpperCase(),
          style: theme.textTheme.labelSmall?.copyWith(
            color: brand.accent,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.4,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          brand.name,
          style: theme.textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          '$greeting · ${brand.tagline}',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _IndustrialTopStrip extends StatelessWidget {
  const _IndustrialTopStrip({required this.brand});
  final CafeBrand brand;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: brand.ink,
        borderRadius: BorderRadius.circular(brand.radius),
        border: Border.all(color: brand.accent, width: 1.5),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: brand.accent,
              borderRadius: BorderRadius.circular(6),
            ),
            alignment: Alignment.center,
            child: Text(
              brand.monogram,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 18,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  brand.name,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.8,
                  ),
                ),
                Text(
                  brand.hours,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.white70,
                  ),
                ),
              ],
            ),
          ),
          Icon(brand.icon, color: brand.darkAccent, size: 26),
        ],
      ),
    );
  }
}

class _CurvedColoredHeader extends StatelessWidget {
  const _CurvedColoredHeader({
    required this.brand,
    required this.greeting,
    required this.g,
    required this.searchField,
  });
  final CafeBrand brand;
  final String greeting;
  final double g;
  final Widget searchField;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: EdgeInsets.fromLTRB(g, 18, g, 22),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [brand.cardGradientStart, brand.cardGradientEnd],
        ),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              BrandBadge(brand: brand, size: 40),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      greeting,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: Colors.white70,
                      ),
                    ),
                    Text(
                      brand.name,
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          searchField,
        ],
      ),
    );
  }
}

class _StoryWelcomeCard extends StatelessWidget {
  const _StoryWelcomeCard({required this.brand, required this.greeting});
  final CafeBrand brand;
  final String greeting;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(brand.radius + 4),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              BrandBadge(brand: brand, size: 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      brand.name,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      '$greeting · ${brand.hours}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            brand.about,
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

class _SpotlightSignatureStage extends StatelessWidget {
  const _SpotlightSignatureStage({
    required this.brand,
    required this.greeting,
    required this.signature,
  });
  final CafeBrand brand;
  final String greeting;
  final Product signature;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [brand.cardGradientStart, brand.cardGradientEnd],
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              BrandBadge(brand: brand, size: 38),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '$greeting · ${brand.name}',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: brand.accent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'İMZA SEÇİM',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              SizedBox(
                width: 72,
                height: 72,
                child: MenuImage.product(signature, radius: 16),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      signature.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      formatPrice(signature.price),
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: brand.darkAccent,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              FilledButton(
                onPressed: () => showProductSheet(context, signature),
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: brand.ink,
                  minimumSize: const Size(0, 42),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                ),
                child: const Text('Ekle'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HorizontalFeaturedCarousel extends StatelessWidget {
  const _HorizontalFeaturedCarousel({required this.items, required this.g});
  final List<Product> items;
  final double g;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 248,
    child: ListView.separated(
      padding: EdgeInsets.symmetric(horizontal: g),
      scrollDirection: Axis.horizontal,
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(width: 12),
      itemBuilder: (_, i) => SizedBox(
        width: 186,
        child: ProductCard(product: items[i]),
      ),
    ),
  );
}

class _AsymmetricBentoSpotlight extends StatelessWidget {
  const _AsymmetricBentoSpotlight({required this.items});
  final List<Product> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    final first = items.first;
    final rest = items.skip(1).take(2).toList();
    return Column(
      children: [
        ProductTile(product: first, showCategory: true),
        if (rest.isNotEmpty) ...[
          const SizedBox(height: 12),
          SizedBox(
            height: 244,
            child: Row(
              children: [
                for (var i = 0; i < rest.length; i++) ...[
                  if (i > 0) const SizedBox(width: 12),
                  Expanded(child: ProductCard(product: rest[i])),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _CategoryBentoGrid extends StatelessWidget {
  const _CategoryBentoGrid({
    required this.all,
    required this.onOpenCategory,
  });
  final List<Product> all;
  final ValueChanged<String> onOpenCategory;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final brand = AppScope.of(context).currentBrand;
    return SliverGrid.builder(
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisExtent: 102,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
      ),
      itemCount: categories.length,
      itemBuilder: (_, i) {
        final c = categories[i];
        final count = productsIn(c.id, all).length;
        return Material(
          color: scheme.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(brand.radius),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => onOpenCategory(c.id),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(brand.radius),
                border: Border.all(color: scheme.outlineVariant),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(c.icon, size: 20, color: brand.accent),
                      const Spacer(),
                      Text(
                        '$count',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Text(
                    c.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    c.tagline,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _CategoryBannerTile extends StatelessWidget {
  const _CategoryBannerTile({
    required this.category,
    required this.count,
    required this.onTap,
  });
  final Category category;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final brand = AppScope.of(context).currentBrand;
    return Material(
      color: scheme.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(brand.radius),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              SizedBox(
                width: 54,
                height: 54,
                child: MenuImage.category(category, radius: 14),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      category.name,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      category.tagline,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '$count ürün',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: brand.accent,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                Icons.chevron_right_rounded,
                color: scheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CompactLoyaltyStrip extends StatelessWidget {
  const _CompactLoyaltyStrip({
    required this.brand,
    required this.state,
    required this.onTap,
  });
  final CafeBrand brand;
  final AppState state;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: brand.ink,
      borderRadius: BorderRadius.circular(brand.radius),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Icon(Icons.card_giftcard_rounded, color: brand.darkAccent),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      brand.loyaltyBadge,
                      style: TextStyle(
                        color: brand.darkAccent,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.1,
                      ),
                    ),
                    Text(
                      '${state.beans}/${AppState.beansPerReward} puan · ${brand.loyaltySubtitle}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: Colors.white70),
            ],
          ),
        ),
      ),
    );
  }
}

class _EditorialMenuRow extends StatelessWidget {
  const _EditorialMenuRow({required this.product});
  final Product product;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final brand = AppScope.of(context).currentBrand;
    return InkWell(
      onTap: () => showProductSheet(context, product),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    product.category.tagline,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: brand.accent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                formatPrice(product.price),
                style: theme.textTheme.labelLarge?.copyWith(
                  color: brand.accent,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HorizontalCategoryRow extends StatelessWidget {
  const _HorizontalCategoryRow({
    required this.g,
    required this.onOpenCategory,
  });
  final double g;
  final ValueChanged<String> onOpenCategory;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 124,
    child: ListView.separated(
      padding: EdgeInsets.symmetric(horizontal: g),
      scrollDirection: Axis.horizontal,
      itemCount: categories.length,
      separatorBuilder: (_, _) => const SizedBox(width: 12),
      itemBuilder: (_, i) => _CategoryChip(
        category: categories[i],
        onTap: () => onOpenCategory(categories[i].id),
      ),
    ),
  );
}

class _ServiceInfoCard extends StatelessWidget {
  const _ServiceInfoCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.storefront_outlined, color: scheme.secondary, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Nasıl hizmet veriyoruz?',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  serviceDescription,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({required this.category, required this.onTap});
  final Category category;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: 96,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Column(
          children: [
            SizedBox(
              width: 88,
              height: 88,
              child: MenuImage.category(category, radius: 22),
            ),
            const SizedBox(height: 8),
            Text(
              category.name,
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w600,
                height: 1.15,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
