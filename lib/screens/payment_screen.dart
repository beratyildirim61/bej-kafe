import 'package:flutter/material.dart';

import '../data/business.dart';
import '../data/menu.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'legal_screen.dart';
import 'paytr_checkout_screen.dart';

IconData _iconFor(PaymentMethod m) => switch (m) {
  PaymentMethod.cash => Icons.payments_rounded,
  PaymentMethod.card => Icons.credit_card_rounded,
  PaymentMethod.beans => Icons.local_cafe_rounded,
  PaymentMethod.online => Icons.lock_rounded,
};

/// Sepetten "Siparişi ver" ile açılır. Ödeme yöntemi seçilip onaylanınca
/// siparişi oluşturur ve [PlacedOrder] ile geri döner.
class PaymentScreen extends StatefulWidget {
  const PaymentScreen({
    super.key,
    required this.type,
    required this.table,
    required this.note,
    this.pickupAt,
  });

  final OrderType type;
  final int? table;
  final String note;
  final DateTime? pickupAt;

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  PaymentMethod? _method;
  bool _submitting = false;
  bool _beansExtrasPrompt = false;

  Future<void> _confirm() async {
    final method = _method;
    if (method == null || _submitting) return;
    setState(() => _submitting = true);
    final state = AppScope.read(context);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    String? paymentRef;
    if (method == PaymentMethod.online) {
      // Ödeme sayfası hazırlanırken kullanıcı bilgilendirilir.
      final closeNotice = _showRedirectNotice();
      try {
        final PaymentSession session;
        try {
          session = await state.payments.start(
            lines: state.cart,
            type: widget.type,
            table: widget.table,
            note: widget.note,
          );
        } finally {
          closeNotice();
        }
        if (!mounted) return;
        final paid = await navigator.push<bool>(
          MaterialPageRoute(
            fullscreenDialog: true,
            builder: (_) =>
                PaytrCheckoutScreen(session: session, payments: state.payments),
          ),
        );
        if (!mounted) return;
        if (paid != true) {
          setState(() => _submitting = false);
          messenger.showSnackBar(
            SnackBar(
              content: Text(
                paid == false
                    ? 'Ödeme tamamlanmadı. Kartından para çekilmedi.'
                    : 'Ödeme onaylanmadı. Kartından çekim olduysa kasaya danış.',
              ),
            ),
          );
          return;
        }
        paymentRef = session.oid;
      } on BackendError catch (e) {
        if (!mounted) return;
        setState(() => _submitting = false);
        messenger.showSnackBar(SnackBar(content: Text(e.message)));
        return;
      }
    }

    try {
      final order = state.placeOrder(
        type: widget.type,
        table: widget.table,
        note: widget.note,
        payment: method,
        pickupAt: widget.pickupAt,
        paymentRef: paymentRef,
      );
      navigator.pop(order);
    } on Object {
      setState(() => _submitting = false);
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Sipariş gönderilemedi, lütfen tekrar deneyin.'),
        ),
      );
    }
  }

  /// "Ödeme adımına yönlendiriliyorsunuz…" penceresini açar; kapatma
  /// fonksiyonunu döner.
  VoidCallback _showRedirectNotice() {
    final route = DialogRoute<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const PopScope(
        canPop: false,
        child: AlertDialog(
          content: Row(
            children: [
              SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2.5),
              ),
              SizedBox(width: 16),
              Expanded(child: Text('Ödeme adımına yönlendiriliyorsunuz…')),
            ],
          ),
        ),
      ),
    );
    final nav = Navigator.of(context)..push(route);
    return () {
      if (route.isActive) nav.removeRoute(route);
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final state = AppScope.of(context);
    final delivery = widget.type == OrderType.table
        ? 'Masa ${widget.table}'
        : widget.pickupAt == null
        ? 'Gel-al'
        : 'Gel-al · ${formatClock(widget.pickupAt!)}';

    return Scaffold(
      appBar: AppBar(title: const Text('Ödeme yöntemi')),
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, c) {
            final g = PageBody.gutter(c.maxWidth);
            return Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: ListView(
                  padding: EdgeInsets.fromLTRB(g, 8, g, 24),
                  children: [
                    // Sipariş özeti
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerLowest,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Ödenecek tutar',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  formatPrice(state.cartPayable),
                                  style: theme.textTheme.headlineMedium,
                                ),
                                Text(
                                  vatNote,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                                if (state.redeemReward)
                                  Text(
                                    'Hediye kahve dahil (−${formatPrice(state.rewardDiscount)})',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                delivery,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                '${state.cartCount} ürün',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Nasıl ödemek istersin?',
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 12),
                    for (final m in PaymentMethod.values)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _buildMethodTile(context, state, m),
                      ),
                    if (_beansExtrasPrompt && state.redeemReward && state.cartPayable > 0) ...[
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF4D6),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: const Color(0xFFD99B52),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.info_outline_rounded,
                              color: Color(0xFF4A3122),
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Ekstrayı sizin ödemeniz gerekiyor. Eğer ödemeyi kabul ediyorsanız diğer 3 seçenekten birine basın ve onunla geri kalan ödemenizi (${formatPrice(state.cartPayable)}) tamamlayın.',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: const Color(0xFF2F251E),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    const SizedBox(height: 8),
                    Text(
                      'Devam ederek aşağıdaki koşulları kabul etmiş '
                      'olursun. Hazırlanmaya başlanmamış siparişler iptal '
                      'edilebilir.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    Wrap(
                      children: [
                        for (final p in [
                          LegalPage.distanceSales,
                          LegalPage.refund,
                          LegalPage.privacy,
                        ])
                          TextButton(
                            onPressed: () =>
                                Navigator.of(context).pushNamed(p.route),
                            child: Text(p.title),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLowest,
          border: Border(top: BorderSide(color: scheme.outlineVariant)),
        ),
        child: SafeArea(
          top: false,
          child: Align(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _method == null || _submitting ? null : _confirm,
                    child: _submitting
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2.5),
                          )
                        : Text(
                            _method == null
                                ? 'Ödeme yöntemi seç'
                                : _method == PaymentMethod.beans
                                ? 'Kahve çekirdeği ile öde · ${formatPrice(state.cartPayable)}'
                                : _method == PaymentMethod.online
                                ? 'Kartla öde · ${formatPrice(state.cartPayable)}'
                                : 'Siparişi onayla · ${formatPrice(state.cartPayable)}',
                          ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMethodTile(
    BuildContext context,
    AppState state,
    PaymentMethod m,
  ) {
    if (m == PaymentMethod.beans) {
      final hasCoupon = state.freeCoffees > 0;
      final canRedeem = hasCoupon && state.rewardDiscount > 0;
      final remaining = state.cartTotal - state.rewardDiscount;
      final note = !hasCoupon
          ? 'Kupon için ${AppState.beansPerReward - state.beans} çekirdek daha topla (${state.beans}/${AppState.beansPerReward})'
          : state.rewardDiscount <= 0
          ? 'Sepetinde kuponla alınabilecek ürün yok'
          : remaining <= 0
          ? '${state.freeCoffees} kuponun hazır (−${formatPrice(state.rewardDiscount)})'
          : '${state.freeCoffees} kuponun hazır (−${formatPrice(state.rewardDiscount)} · kalan ${formatPrice(remaining)})';

      return _MethodTile(
        method: m,
        selected: _method == PaymentMethod.beans || (_beansExtrasPrompt && state.redeemReward),
        note: note,
        onTap: canRedeem
            ? () {
                state.redeemReward = true;
                setState(() {
                  if (remaining <= 0) {
                    _method = PaymentMethod.beans;
                    _beansExtrasPrompt = false;
                  } else {
                    _beansExtrasPrompt = true;
                    if (_method == PaymentMethod.beans) _method = null;
                  }
                });
              }
            : null,
      );
    }

    return _MethodTile(
      method: m,
      selected: _method == m,
      onTap: m.available
          ? () => setState(() => _method = m)
          : null,
    );
  }
}

class _MethodTile extends StatelessWidget {
  const _MethodTile({
    required this.method,
    required this.selected,
    required this.onTap,
    this.note,
  });

  final PaymentMethod method;
  final bool selected;
  final String? note;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final enabled = onTap != null;

    return Semantics(
      selected: selected,
      button: true,
      enabled: enabled,
      child: Opacity(
        opacity: enabled ? 1 : 0.5,
        child: Material(
          color: scheme.surfaceContainerLowest,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(
              color: selected ? scheme.primary : scheme.outlineVariant,
              width: selected ? 2 : 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: selected
                          ? scheme.primary
                          : scheme.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      _iconFor(method),
                      color: selected ? scheme.onPrimary : scheme.onSurface,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              method.label,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (!method.available)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: Brand.red.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  'Yakında',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: scheme.secondary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          note ?? method.description,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    selected
                        ? Icons.radio_button_checked_rounded
                        : Icons.radio_button_unchecked_rounded,
                    color: selected ? scheme.primary : scheme.outline,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
