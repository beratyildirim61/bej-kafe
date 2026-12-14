import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../theme.dart';

/// Kampanya kartları için Bej temasına uyumlu sıcak renk paletleri.
const campaignPalettes = <(Color start, Color end, Color badge, String label)>[
  (Color(0xFF2F251E), Color(0xFF6E432D), Color(0xFFD99B52), 'Kahve'),
  (Color(0xFF233026), Color(0xFF4C6444), Color(0xFFA3B88C), 'Zeytin'),
  (Color(0xFF4A3122), Color(0xFF9C6639), Color(0xFFE7B874), 'Karamel'),
  (Color(0xFF3A2430), Color(0xFF7B3D54), Color(0xFFE08EA6), 'Böğürtlen'),
];

/// Kahve çekirdeklerinin üzerinde sürekli sağa kayan kampanya vitrini.
class CampaignCarousel extends StatefulWidget {
  const CampaignCarousel({super.key});

  @override
  State<CampaignCarousel> createState() => _CampaignCarouselState();
}

class _CampaignCarouselState extends State<CampaignCarousel> {
  static const _autoPlayInterval = Duration(seconds: 4);
  static const _slideDuration = Duration(milliseconds: 550);
  static const _virtualStart = 10000;

  late final PageController _controller;
  Timer? _timer;
  int _pageIndex = _virtualStart;
  bool _userDragging = false;

  @override
  void initState() {
    super.initState();
    _controller = PageController(
      initialPage: _virtualStart,
      viewportFraction: 0.92,
    );
    _startAutoPlay();
  }

  void _startAutoPlay() {
    _timer?.cancel();
    _timer = Timer.periodic(_autoPlayInterval, (_) {
      if (!mounted || _userDragging || !_controller.hasClients) return;
      final count = AppScope.read(context).campaigns.length;
      if (count <= 1) return;
      final next = _pageIndex + 1;
      _controller.animateToPage(
        next,
        duration: _slideDuration,
        curve: Curves.easeInOutCubic,
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _openDetail(BuildContext context, Campaign c, Uint8List? image) {
    final palette = campaignPalettes[c.colorIndex % campaignPalettes.length];
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) {
        final theme = Theme.of(ctx);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (image != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: AspectRatio(
                      aspectRatio: 16 / 9,
                      child: Image.memory(image, fit: BoxFit.cover),
                    ),
                  ),
                if (image != null) const SizedBox(height: 16),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: palette.$1,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      c.badge.toUpperCase(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.1,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(c.title, style: theme.textTheme.headlineSmall),
                const SizedBox(height: 8),
                Text(
                  c.subtitle,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Tamam'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final items = state.campaigns;
    if (items.isEmpty) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final brand = state.currentBrand;
    final activeDot = _pageIndex % items.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(
              Icons.local_offer_rounded,
              size: 18,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(width: 6),
            Text('Kampanyalar', style: theme.textTheme.titleMedium),
            const Spacer(),
            if (items.length > 1)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < items.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 240),
                      margin: const EdgeInsets.only(left: 5),
                      width: i == activeDot ? 18 : 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: i == activeDot
                            ? theme.colorScheme.primary
                            : theme.colorScheme.outlineVariant,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                ],
              ),
          ],
        ),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, constraints) {
            final cardHeight = constraints.maxWidth >= 600 ? 380.0 : 290.0;
            return SizedBox(
              height: cardHeight,
              child: items.length == 1
                  ? _CampaignCard(
                      campaign: items.first,
                      image: state.campaignImage(items.first),
                      radius: (brand.radius + 6).clamp(14, 26),
                      onTap: () => _openDetail(
                        context,
                        items.first,
                        state.campaignImage(items.first),
                      ),
                    )
                  : NotificationListener<ScrollNotification>(
                      onNotification: (n) {
                        if (n is ScrollStartNotification &&
                            n.dragDetails != null) {
                          _userDragging = true;
                        } else if (n is ScrollEndNotification) {
                          _userDragging = false;
                        }
                        return false;
                      },
                      child: PageView.builder(
                        controller: _controller,
                        padEnds: false,
                        onPageChanged: (i) => setState(() => _pageIndex = i),
                        itemBuilder: (context, index) {
                          final c = items[index % items.length];
                          final img = state.campaignImage(c);
                          return Padding(
                            padding: const EdgeInsets.only(right: 12),
                            child: _CampaignCard(
                              campaign: c,
                              image: img,
                              radius: (brand.radius + 6).clamp(14, 26),
                              onTap: () => _openDetail(context, c, img),
                            ),
                          );
                        },
                      ),
                    ),
            );
          },
        ),
      ],
    );
  }
}

class _CampaignCard extends StatelessWidget {
  const _CampaignCard({
    required this.campaign,
    required this.image,
    required this.radius,
    required this.onTap,
  });

  final Campaign campaign;
  final Uint8List? image;
  final double radius;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette =
        campaignPalettes[campaign.colorIndex % campaignPalettes.length];

    final hasText =
        campaign.title.isNotEmpty ||
        campaign.subtitle.isNotEmpty ||
        campaign.badge.isNotEmpty;

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(radius),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (image != null)
              Image.memory(image!, fit: BoxFit.cover, gaplessPlayback: true)
            else
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [palette.$1, palette.$2],
                  ),
                ),
              ),
            if (image != null && hasText)
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.18),
                      Colors.black.withValues(alpha: 0.72),
                    ],
                  ),
                ),
              )
            else if (image == null)
              Positioned(
                right: -18,
                bottom: -18,
                child: Icon(
                  Icons.local_cafe_rounded,
                  size: 118,
                  color: Colors.white.withValues(alpha: 0.08),
                ),
              ),
            if (hasText)
              Padding(
                padding: const EdgeInsets.all(22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (campaign.badge.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: palette.$3.withValues(alpha: 0.92),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          campaign.badge.toUpperCase(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Brand.ink,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.1,
                          ),
                        ),
                      ),
                    const Spacer(),
                    if (campaign.title.isNotEmpty)
                      Text(
                        campaign.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          height: 1.15,
                        ),
                      ),
                    if (campaign.subtitle.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        campaign.subtitle,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: Colors.white.withValues(alpha: 0.88),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Uygulama içi kampanya bildirimlerini gösteren alt sayfa.
void showNotificationsSheet(BuildContext context) {
  final state = AppScope.read(context);
  state.markAllNotificationsRead();

  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (ctx) {
      final theme = Theme.of(ctx);
      final scheme = theme.colorScheme;
      final list = AppScope.of(ctx).notifications;
      return SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(ctx).height * 0.72,
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.notifications_rounded,
                      color: scheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Text('Bildirimler', style: theme.textTheme.titleLarge),
                  ],
                ),
                const SizedBox(height: 12),
                if (list.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 32),
                    child: Column(
                      children: [
                        Icon(
                          Icons.notifications_none_rounded,
                          size: 44,
                          color: scheme.onSurfaceVariant,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Henüz bildirim yok',
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Yeni kampanya duyuruları burada görünecek.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: list.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (_, i) {
                        final n = list[i];
                        return Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: scheme.surfaceContainerLow,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              CircleAvatar(
                                radius: 18,
                                backgroundColor: scheme.primaryContainer,
                                child: Icon(
                                  Icons.campaign_rounded,
                                  size: 18,
                                  color: scheme.onPrimaryContainer,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            n.title,
                                            style: theme.textTheme.titleSmall
                                                ?.copyWith(
                                                  fontWeight: FontWeight.w700,
                                                ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          formatClock(n.sentAt),
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                                color: scheme.onSurfaceVariant,
                                              ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      n.body,
                                      style: theme.textTheme.bodyMedium
                                          ?.copyWith(
                                            color: scheme.onSurfaceVariant,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      },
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
