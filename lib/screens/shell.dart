import 'package:flutter/material.dart';

import '../data/menu.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/brand_badge.dart';
import 'cart_screen.dart';
import 'home_screen.dart';
import 'menu_screen.dart';
import 'orders_screen.dart';
import 'profile_screen.dart';

/// Telefonda tema varyantına göre farklı alt gezinme çubuğu (klasik, yüzen
/// pill, üst çizgili veya koyu VIP dock), tablet ve masaüstünde yan ray.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;
  String _category = categories.first.id;

  void _go(int i) => setState(() => _index = i);

  void _openCategory(String id) => setState(() {
    _category = id;
    _index = 1;
  });

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final brand = state.currentBrand;
    final variant = brand.layoutVariant;
    final count = state.cartCount;
    final activeCategory = categories.any((c) => c.id == _category)
        ? _category
        : categories.first.id;
    final width = MediaQuery.sizeOf(context).width;
    final rail = width >= Breakpoints.tablet;
    final extended = width >= Breakpoints.desktop;

    Widget cartIcon(bool selected, {Color? color}) => Badge(
      isLabelVisible: count > 0,
      label: Text('$count'),
      backgroundColor: Brand.red,
      child: Icon(
        selected ? Icons.shopping_bag_rounded : Icons.shopping_bag_outlined,
        color: color,
      ),
    );

    final isAdmin = state.isAdmin;
    IconData profileIcon(bool selected) => isAdmin
        ? (selected
              ? Icons.admin_panel_settings_rounded
              : Icons.admin_panel_settings_outlined)
        : (selected ? Icons.person_rounded : Icons.person_outline_rounded);

    final pages = [
      HomeScreen(onOpenCategory: _openCategory),
      MenuScreen(
        selected: activeCategory,
        onSelect: (id) => setState(() => _category = id),
      ),
      CartScreen(onBrowse: () => _go(1), onOrdered: () => _go(3)),
      OrdersScreen(onBrowse: () => _go(1)),
      ProfileScreen(onBrowse: () => _openCategory(categories.first.id)),
    ];

    final body = IndexedStack(index: _index, children: pages);

    if (!rail) {
      final navItems = [
        (
          icon: Icons.home_outlined,
          selectedIcon: Icons.home_rounded,
          label: 'Ana Sayfa',
          isCart: false,
        ),
        (
          icon: Icons.menu_book_outlined,
          selectedIcon: Icons.menu_book_rounded,
          label: 'Menü',
          isCart: false,
        ),
        (
          icon: Icons.shopping_bag_outlined,
          selectedIcon: Icons.shopping_bag_rounded,
          label: 'Sepet',
          isCart: true,
        ),
        (
          icon: Icons.receipt_long_outlined,
          selectedIcon: Icons.receipt_long_rounded,
          label: 'Siparişler',
          isCart: false,
        ),
        (
          icon: profileIcon(false),
          selectedIcon: profileIcon(true),
          label: 'Profil',
          isCart: false,
        ),
      ];

      // Varyantlara göre 4 farklı alt navigasyon stili
      if (variant == 1 || variant == 3 || variant == 7) {
        return Scaffold(
          body: body,
          bottomNavigationBar: _FloatingPillDock(
            index: _index,
            onSelect: _go,
            items: navItems,
            cartCount: count,
            darkDock: false,
          ),
        );
      }
      if (variant == 6 || variant == 9) {
        return Scaffold(
          body: body,
          bottomNavigationBar: _FloatingPillDock(
            index: _index,
            onSelect: _go,
            items: navItems,
            cartCount: count,
            darkDock: true,
          ),
        );
      }
      if (variant == 2 || variant == 5) {
        return Scaffold(
          body: body,
          bottomNavigationBar: _TopIndicatorBar(
            index: _index,
            onSelect: _go,
            items: navItems,
            cartCount: count,
          ),
        );
      }

      return Scaffold(
        body: body,
        bottomNavigationBar: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: _go,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          destinations: [
            const NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home_rounded),
              label: 'Ana Sayfa',
            ),
            const NavigationDestination(
              icon: Icon(Icons.menu_book_outlined),
              selectedIcon: Icon(Icons.menu_book_rounded),
              label: 'Menü',
            ),
            NavigationDestination(
              icon: cartIcon(false),
              selectedIcon: cartIcon(true),
              label: 'Sepet',
            ),
            const NavigationDestination(
              icon: Icon(Icons.receipt_long_outlined),
              selectedIcon: Icon(Icons.receipt_long_rounded),
              label: 'Siparişler',
            ),
            NavigationDestination(
              icon: Icon(profileIcon(false)),
              selectedIcon: Icon(profileIcon(true)),
              label: 'Profil',
            ),
          ],
        ),
      );
    }

    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: Row(
        children: [
          SafeArea(
            right: false,
            child: NavigationRail(
              extended: extended,
              minExtendedWidth: 220,
              selectedIndex: _index,
              onDestinationSelected: _go,
              labelType: extended
                  ? NavigationRailLabelType.none
                  : NavigationRailLabelType.all,
              leading: Padding(
                padding: const EdgeInsets.fromLTRB(8, 12, 8, 20),
                child: extended
                    ? SizedBox(
                        width: 196,
                        child: BrandBadge(
                          brand: state.currentBrand,
                          size: 44,
                          showName: true,
                        ),
                      )
                    : BrandBadge(brand: state.currentBrand, size: 44),
              ),
              destinations: [
                const NavigationRailDestination(
                  icon: Icon(Icons.home_outlined),
                  selectedIcon: Icon(Icons.home_rounded),
                  label: Text('Ana Sayfa'),
                ),
                const NavigationRailDestination(
                  icon: Icon(Icons.menu_book_outlined),
                  selectedIcon: Icon(Icons.menu_book_rounded),
                  label: Text('Menü'),
                ),
                NavigationRailDestination(
                  icon: cartIcon(false),
                  selectedIcon: cartIcon(true),
                  label: const Text('Sepet'),
                ),
                const NavigationRailDestination(
                  icon: Icon(Icons.receipt_long_outlined),
                  selectedIcon: Icon(Icons.receipt_long_rounded),
                  label: Text('Siparişler'),
                ),
                NavigationRailDestination(
                  icon: Icon(profileIcon(false)),
                  selectedIcon: Icon(profileIcon(true)),
                  label: const Text('Profil'),
                ),
              ],
            ),
          ),
          VerticalDivider(width: 1, color: scheme.outlineVariant),
          Expanded(child: body),
        ],
      ),
    );
  }
}

typedef _NavItem = ({
  IconData icon,
  IconData selectedIcon,
  String label,
  bool isCart,
});

/// Yüzen yuvarlatılmış alt dock (açık veya koyu VIP stil).
class _FloatingPillDock extends StatelessWidget {
  const _FloatingPillDock({
    required this.index,
    required this.onSelect,
    required this.items,
    required this.cartCount,
    required this.darkDock,
  });

  final int index;
  final ValueChanged<int> onSelect;
  final List<_NavItem> items;
  final int cartCount;
  final bool darkDock;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final brand = AppScope.of(context).currentBrand;
    final bg = darkDock ? brand.ink : scheme.surfaceContainerLowest;
    final fgActive = darkDock ? Colors.white : scheme.onPrimary;
    final fgInactive = darkDock
        ? Colors.white.withValues(alpha: 0.62)
        : scheme.onSurfaceVariant;
    final pillColor = darkDock ? brand.accent : scheme.primary;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 6, 14, 12),
        child: Container(
          height: 64,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: darkDock
                  ? Colors.white.withValues(alpha: 0.12)
                  : scheme.outlineVariant,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: darkDock ? 0.28 : 0.10),
                blurRadius: 20,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(22),
                    onTap: () => onSelect(i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(
                        vertical: 6,
                        horizontal: 2,
                      ),
                      decoration: BoxDecoration(
                        color: i == index ? pillColor : Colors.transparent,
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Badge(
                            isLabelVisible: items[i].isCart && cartCount > 0,
                            label: Text('$cartCount'),
                            backgroundColor: brand.accent,
                            child: Icon(
                              i == index
                                  ? items[i].selectedIcon
                                  : items[i].icon,
                              size: 21,
                              color: i == index ? fgActive : fgInactive,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            items[i].label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: i == index
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: i == index ? fgActive : fgInactive,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Üstte kalın vurgu çizgili keskin alt bar.
class _TopIndicatorBar extends StatelessWidget {
  const _TopIndicatorBar({
    required this.index,
    required this.onSelect,
    required this.items,
    required this.cartCount,
  });

  final int index;
  final ValueChanged<int> onSelect;
  final List<_NavItem> items;
  final int cartCount;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final brand = AppScope.of(context).currentBrand;
    return Material(
      color: scheme.surfaceContainerLowest,
      child: SafeArea(
        top: false,
        child: Container(
          height: 62,
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: scheme.outlineVariant)),
          ),
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: InkWell(
                    onTap: () => onSelect(i),
                    child: Column(
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          height: 3,
                          width: i == index ? 36 : 0,
                          decoration: BoxDecoration(
                            color: brand.accent,
                            borderRadius: const BorderRadius.vertical(
                              bottom: Radius.circular(4),
                            ),
                          ),
                        ),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Badge(
                                isLabelVisible:
                                    items[i].isCart && cartCount > 0,
                                label: Text('$cartCount'),
                                backgroundColor: brand.accent,
                                child: Icon(
                                  i == index
                                      ? items[i].selectedIcon
                                      : items[i].icon,
                                  size: 22,
                                  color: i == index
                                      ? brand.accent
                                      : scheme.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                items[i].label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: i == index
                                      ? FontWeight.w800
                                      : FontWeight.w500,
                                  color: i == index
                                      ? scheme.onSurface
                                      : scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
