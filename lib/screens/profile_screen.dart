import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/brand_badge.dart';
import '../widgets/common.dart';
import '../widgets/loyalty.dart';
import 'admin_panel.dart';
import 'legal_screen.dart';

/// Profilim: giriş yapılmasa da özet, favoriler, ayarlar ve bilgiler görünür.
/// Giriş telefon numarasıyla doğrudan yapılır (SMS doğrulaması yoktur).
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, this.onBrowse});

  final VoidCallback? onBrowse;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = AppScope.of(context);
    final user = state.user;

    return NarrowPage(
      maxWidth: 560,
      children: [
        Text('Profilim', style: theme.textTheme.headlineMedium),
        const SizedBox(height: 16),
        if (!state.authReady)
          const _Card(
            child: SizedBox(
              height: 72,
              child: Center(child: CircularProgressIndicator()),
            ),
          )
        else if (user == null)
          const _GuestCard()
        else
          _AccountCard(user: user),
        const SizedBox(height: 12),
        LoyaltyCard(onBrowse: onBrowse),
        if (state.isAdmin) ...[const SizedBox(height: 12), _AdminEntry()],
        const SizedBox(height: 24),
        const _SectionTitle('Ayarlar'),
        const _Card(
          padding: EdgeInsets.fromLTRB(18, 14, 18, 16),
          child: _ThemePicker(),
        ),
        const SizedBox(height: 24),
        const _SectionTitle('Bilgi'),
        const _InfoList(),
        if (user != null) ...[
          const SizedBox(height: 24),
          OutlinedButton.icon(
            onPressed: state.logout,
            style: OutlinedButton.styleFrom(minimumSize: const Size(0, 52)),
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Çıkış yap'),
          ),
        ],
        const SizedBox(height: 24),
        Center(
          child: BrandBadge(
            brand: state.currentBrand,
            size: 36,
            showName: true,
          ),
        ),
      ],
    );
  }
}

/// Dar ekranda tam genişlik, geniş ekranda ortada sabit genişlikte kaydırılabilir
/// sayfa gövdesi.
class NarrowPage extends StatelessWidget {
  const NarrowPage({super.key, required this.children, this.maxWidth = 520});
  final List<Widget> children;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: LayoutBuilder(
        builder: (context, c) {
          final g = PageBody.gutter(c.maxWidth);
          return Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxWidth + g * 2),
              child: ListView(
                padding: EdgeInsets.fromLTRB(g, 16, g, 32),
                children: children,
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child, this.padding = const EdgeInsets.all(18)});
  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(24),
    ),
    child: child,
  );
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: 4, bottom: 10),
    child: Text(text, style: Theme.of(context).textTheme.titleLarge),
  );
}

// ------------------------------------------------------------ Hesap

class _GuestCard extends StatefulWidget {
  const _GuestCard();

  @override
  State<_GuestCard> createState() => _GuestCardState();
}

class _GuestCardState extends State<_GuestCard> {
  bool _busy = false;

  Future<void> _enter({required bool admin}) async {
    if (_busy) return;
    setState(() => _busy = true);
    final err = await AppScope.read(context).quickSignIn(admin: admin);
    if (!mounted) return;
    setState(() => _busy = false);
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
      return;
    }
    if (admin) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const AdminPanel()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 30,
                backgroundColor: scheme.surfaceContainerHigh,
                child: Icon(
                  Icons.person_rounded,
                  size: 32,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Misafir', style: theme.textTheme.titleLarge),
                    Text(
                      'Tek dokunuşla giriş yap, çekirdeklerin seninle gelsin.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _busy ? null : () => _enter(admin: false),
            style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
            icon: const Icon(Icons.person_rounded),
            label: const Text('Müşteri girişi'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _busy ? null : () => _enter(admin: true),
            style: OutlinedButton.styleFrom(minimumSize: const Size(0, 52)),
            icon: const Icon(Icons.admin_panel_settings_rounded),
            label: const Text('Admin girişi'),
          ),
        ],
      ),
    );
  }
}

class _AccountCard extends StatelessWidget {
  const _AccountCard({required this.user});
  final BackendUser user;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final phone = user.phone.isEmpty ? '' : AppState.formatPhone(user.phone);
    final display = user.name.isNotEmpty
        ? user.name
        : phone.isNotEmpty
        ? phone
        : (user.isAdmin ? 'Admin' : 'Müşteri');

    return _Card(
      child: Row(
        children: [
          CircleAvatar(
            radius: 30,
            backgroundColor: user.isAdmin ? Brand.ink : scheme.primary,
            child: Icon(
              user.isAdmin
                  ? Icons.admin_panel_settings_rounded
                  : Icons.person_rounded,
              color: user.isAdmin ? Brand.red : scheme.onPrimary,
              size: 32,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  display,
                  style: theme.textTheme.titleLarge,
                  overflow: TextOverflow.ellipsis,
                ),
                if (phone.isNotEmpty && display != phone)
                  Text(
                    phone,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    if (user.isAdmin)
                      const _Tag(
                        icon: Icons.admin_panel_settings_rounded,
                        text: 'Admin',
                        highlight: true,
                      )
                    else
                      const _Tag(
                        icon: Icons.person_rounded,
                        text: 'Müşteri',
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.icon, required this.text, this.highlight = false});
  final IconData icon;
  final String text;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fg = highlight ? Colors.white : scheme.onSurfaceVariant;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: highlight ? Brand.red : scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: fg),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              text,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: fg,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminEntry extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: Brand.ink,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsets.fromLTRB(18, 8, 14, 8),
        leading: Icon(
          Icons.admin_panel_settings_rounded,
          color: Brand.red,
        ),
        title: Text(
          'Admin paneli',
          style: theme.textTheme.titleMedium?.copyWith(color: Colors.white),
        ),
        subtitle: const Text(
          'Kategorilere ürün ekle, ürünleri yönet',
          style: TextStyle(color: Colors.white70),
        ),
        trailing: const Icon(Icons.chevron_right_rounded, color: Colors.white),
        onTap: () => Navigator.of(
          context,
        ).push(MaterialPageRoute<void>(builder: (_) => const AdminPanel())),
      ),
    );
  }
}

// ------------------------------------------------------------ Ayarlar

class _ThemePicker extends StatelessWidget {
  const _ThemePicker();

  @override
  Widget build(BuildContext context) {
    final notifier = AppScope.of(context).themeMode;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(
              Icons.palette_rounded,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 12),
            Text('Görünüm', style: Theme.of(context).textTheme.titleMedium),
          ],
        ),
        const SizedBox(height: 12),
        ValueListenableBuilder(
          valueListenable: notifier,
          builder: (context, mode, _) => Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (m, icon, label) in const [
                (ThemeMode.system, Icons.brightness_auto_rounded, 'Sistem'),
                (ThemeMode.light, Icons.light_mode_rounded, 'Açık'),
                (ThemeMode.dark, Icons.dark_mode_rounded, 'Koyu'),
              ])
                ChoiceChip(
                  avatar: Icon(icon, size: 18),
                  showCheckmark: false,
                  label: Text(label),
                  selected: mode == m,
                  onSelected: (_) => notifier.value = m,
                ),
            ],
          ),
        ),
      ],
    );
  }
}

// ------------------------------------------------------------ Bilgi

class _InfoList extends StatelessWidget {
  const _InfoList();

  void _show(BuildContext context, String title, List<String> lines) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final l in lines)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(l),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tamam'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final payments = PaymentMethod.values
        .where((p) => p.available)
        .map((p) => p.label)
        .join(', ');
    Widget tile(IconData icon, String title, String sub, VoidCallback onTap) =>
        ListTile(
          leading: Icon(icon),
          title: Text(title),
          subtitle: Text(sub),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: onTap,
        );

    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          tile(
            Icons.payments_outlined,
            'Ödeme seçenekleri',
            payments,
            () => _show(context, 'Ödeme seçenekleri', [
              for (final p in PaymentMethod.values)
                '${p.label}: ${p.available ? p.description : 'Yakında'}',
            ]),
          ),
          const Divider(height: 1, indent: 16, endIndent: 16),
          for (final p in LegalPage.values) ...[
            tile(p.icon, p.title, switch (p) {
              LegalPage.contact => 'Adres, telefon, e-posta',
              LegalPage.distanceSales => 'Sipariş ve teslimat koşulları',
              LegalPage.privacy => 'Hangi bilgiler, neden kullanılıyor?',
              LegalPage.refund => 'Sipariş iptali ve iade',
            }, () => Navigator.of(context).pushNamed(p.route)),
            const Divider(height: 1, indent: 16, endIndent: 16),
          ],
          tile(
            Icons.info_outline_rounded,
            'Uygulama hakkında',
            AppScope.of(context).currentBrand.name,
            () {
              final b = AppScope.read(context).currentBrand;
              showAboutDialog(
                context: context,
                applicationName: b.name,
                applicationVersion: '1.0.0',
                applicationIcon: BrandBadge(brand: b, size: 56),
              );
            },
          ),
        ],
      ),
    );
  }
}
