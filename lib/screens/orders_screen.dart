import 'package:flutter/material.dart';

import '../data/menu.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';

class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key, required this.onBrowse});
  final VoidCallback onBrowse;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final orders = AppScope.of(context).orders;

    return SafeArea(
      bottom: false,
      child: LayoutBuilder(
        builder: (context, c) {
          final g = PageBody.gutter(c.maxWidth);
          final cols =
              ((c.maxWidth.clamp(0, Breakpoints.contentMax) - g * 2) / 420)
                  .floor()
                  .clamp(1, 2);
          return PageBody(
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(g, 16, g, 16),
                  sliver: SliverToBoxAdapter(
                    child: Text(
                      'Siparişlerim',
                      style: theme.textTheme.headlineMedium,
                    ),
                  ),
                ),
                if (orders.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: EmptyState(
                      icon: Icons.receipt_long_outlined,
                      title: 'Henüz siparişin yok',
                      message: 'Verdiğin siparişler burada listelenir.',
                      action: FilledButton(
                        onPressed: onBrowse,
                        child: const Text('Menüye göz at'),
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(g, 0, g, 32),
                    sliver: SliverList.builder(
                      itemCount: (orders.length / cols).ceil(),
                      itemBuilder: (_, row) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (var i = 0; i < cols; i++) ...[
                                if (i > 0) const SizedBox(width: 12),
                                Expanded(
                                  child: row * cols + i < orders.length
                                      ? _OrderCard(
                                          order: orders[row * cols + i],
                                        )
                                      : const SizedBox.shrink(),
                                ),
                              ],
                            ],
                          ),
                        ),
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
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order});
  final PlacedOrder order;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final t = order.createdAt;
    final time =
        '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Sipariş #${order.number}',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Brand.red.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Hazırlanıyor',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: scheme.secondary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '$time · ${order.deliveryLabel} · ${order.itemCount} ürün · ${order.payment.label}',
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          for (final l in order.lines)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 28,
                    child: Text(
                      '${l.quantity}×',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      l.summary.isEmpty
                          ? l.product.name
                          : '${l.product.name} (${l.summary})',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(formatPrice(l.total)),
                ],
              ),
            ),
          if (order.note.isNotEmpty) ...[
            const SizedBox(height: 6),
            // Not, düz metin olarak gösterilir (HTML/markdown yorumlanmaz).
            Text(
              'Not: ${order.note}',
              style: theme.textTheme.bodySmall?.copyWith(
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
          const Spacer(),
          const Divider(height: 24),
          Row(
            children: [
              const Expanded(child: Text('Toplam')),
              Text(
                formatPrice(order.total),
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
