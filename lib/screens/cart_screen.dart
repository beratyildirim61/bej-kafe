import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/menu.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'payment_screen.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({
    super.key,
    required this.onBrowse,
    required this.onOrdered,
  });

  final VoidCallback onBrowse;
  final VoidCallback onOrdered;

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final _form = GlobalKey<FormState>();
  final _table = TextEditingController();
  final _note = TextEditingController();
  OrderType _type = OrderType.table;
  DateTime? _pickupAt;
  bool _submitting = false;

  Future<void> _pickTime() async {
    final now = DateTime.now();
    final suggested = _pickupAt ?? now.add(const Duration(minutes: 15));
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(suggested),
      helpText: 'Teslim alma saati',
      cancelText: 'Vazgeç',
      confirmText: 'Seç',
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (t == null || !mounted) return;
    var at = DateTime(now.year, now.month, now.day, t.hour, t.minute);
    // Gece yarısını geçen seçim (ör. 23:30'da 00:15) ertesi güne sayılır.
    if (at.isBefore(now) && now.difference(at) > const Duration(hours: 12)) {
      at = at.add(const Duration(days: 1));
    }
    final err = AppState.validatePickup(at, now: now);
    if (err != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(err)));
      return;
    }
    setState(() => _pickupAt = at);
  }

  @override
  void dispose() {
    _table.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    if (!(_form.currentState?.validate() ?? false)) return;
    final pickup = _type == OrderType.takeaway ? _pickupAt : null;
    final pickupErr = AppState.validatePickup(pickup);
    if (pickupErr != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$pickupErr. Lütfen saati yeniden seç.')),
      );
      setState(() => _pickupAt = null);
      return;
    }
    setState(() => _submitting = true);
    // Önce ödeme yöntemi seçilir; sipariş ödeme ekranında onaylanınca oluşur.
    final order = await Navigator.of(context).push<PlacedOrder>(
      MaterialPageRoute(
        builder: (_) => PaymentScreen(
          type: _type,
          table: _type == OrderType.table
              ? int.parse(_table.text.trim())
              : null,
          note: _note.text,
          pickupAt: pickup,
        ),
      ),
    );
    if (!mounted) return;
    setState(() => _submitting = false);
    if (order == null) return; // Kullanıcı geri döndü.
    _note.clear();
    _pickupAt = null;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.check_circle_rounded, size: 48),
        title: Text('Sipariş #${order.number} alındı'),
        content: Text(
          '${order.type == OrderType.table
              ? 'Siparişiniz hazırlanınca ${order.table} numaralı masaya getirilecek.'
              : order.pickupAt != null
              ? 'Siparişiniz saat ${formatClock(order.pickupAt!)}\'da hazır olacak, kasadan teslim alabilirsiniz.'
              : 'Siparişiniz hazırlanınca kasadan teslim alabilirsiniz.'}\n'
          '${order.discount > 0 ? 'Hediye kahve: −${formatPrice(order.discount)}\n' : ''}'
          'Ödeme: ${order.payment.label} · ${formatPrice(order.total)}',
          textAlign: TextAlign.center,
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tamam'),
          ),
        ],
      ),
    );
    widget.onOrdered();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = AppScope.of(context);
    final lines = state.cart;

    return SafeArea(
      bottom: false,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final g = PageBody.gutter(width);
          final twoColumn = width >= 900;

          final title = Padding(
            padding: EdgeInsets.fromLTRB(g, 16, g, 8),
            child: Text('Sepetim', style: theme.textTheme.headlineMedium),
          );

          if (lines.isEmpty) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PageBody(child: title),
                Expanded(
                  child: EmptyState(
                    icon: Icons.shopping_bag_outlined,
                    title: 'Sepetin boş',
                    message: 'Menüden beğendiğin ürünleri ekleyerek başla.',
                    action: FilledButton(
                      onPressed: widget.onBrowse,
                      child: const Text('Menüye git'),
                    ),
                  ),
                ),
              ],
            );
          }

          final lineList = [
            for (final l in lines)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _CartLineTile(line: l),
              ),
          ];
          final checkout = _Checkout(
            formKey: _form,
            table: _table,
            note: _note,
            type: _type,
            onType: (t) => setState(() => _type = t),
            pickupAt: _pickupAt,
            onPickTime: _pickTime,
            onClearTime: () => setState(() => _pickupAt = null),
            total: state.cartTotal,
            count: state.cartCount,
            submitting: _submitting,
            onSubmit: _submit,
          );

          return PageBody(
            child: twoColumn
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      title,
                      Expanded(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: ListView(
                                padding: EdgeInsets.fromLTRB(g, 8, 12, 32),
                                children: lineList,
                              ),
                            ),
                            SizedBox(
                              width: 400,
                              child: SingleChildScrollView(
                                padding: EdgeInsets.fromLTRB(12, 8, g, 32),
                                child: checkout,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  )
                : ListView(
                    padding: EdgeInsets.only(bottom: 24),
                    children: [
                      title,
                      Padding(
                        padding: EdgeInsets.fromLTRB(g, 8, g, 8),
                        child: Column(children: lineList),
                      ),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: g),
                        child: checkout,
                      ),
                    ],
                  ),
          );
        },
      ),
    );
  }
}

class _CartLineTile extends StatelessWidget {
  const _CartLineTile({required this.line});
  final CartLine line;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final state = AppScope.read(context);
    final summary = line.summary;

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 64,
            height: 64,
            child: MenuImage.product(line.product, radius: 14),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  line.product.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (summary.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    summary,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  alignment: WrapAlignment.spaceBetween,
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    QuantityStepper(
                      value: line.quantity,
                      min: 0,
                      compact: true,
                      onChanged: (v) =>
                          state.changeQuantity(line, v - line.quantity),
                    ),
                    Text(
                      formatPrice(line.total),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Kaldır',
            visualDensity: VisualDensity.compact,
            onPressed: () => state.removeLine(line),
            icon: Icon(Icons.close_rounded, color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class _Checkout extends StatelessWidget {
  const _Checkout({
    required this.formKey,
    required this.table,
    required this.note,
    required this.type,
    required this.onType,
    required this.pickupAt,
    required this.onPickTime,
    required this.onClearTime,
    required this.total,
    required this.count,
    required this.submitting,
    required this.onSubmit,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController table;
  final TextEditingController note;
  final OrderType type;
  final ValueChanged<OrderType> onType;
  final DateTime? pickupAt;
  final VoidCallback onPickTime;
  final VoidCallback onClearTime;
  final int total;
  final int count;
  final bool submitting;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final state = AppScope.of(context);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Form(
        key: formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Teslimat', style: theme.textTheme.titleMedium),
            const SizedBox(height: 12),
            SegmentedButton<OrderType>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(
                  value: OrderType.table,
                  icon: Icon(Icons.table_restaurant_rounded),
                  label: Text('Masaya'),
                ),
                ButtonSegment(
                  value: OrderType.takeaway,
                  icon: Icon(Icons.shopping_bag_rounded),
                  label: Text('Gel-al'),
                ),
              ],
              selected: {type},
              onSelectionChanged: (s) => onType(s.first),
            ),
            if (type == OrderType.table) ...[
              const SizedBox(height: 14),
              TextFormField(
                controller: table,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(2),
                ],
                decoration: const InputDecoration(
                  labelText: 'Masa numarası',
                  prefixIcon: Icon(Icons.tag_rounded),
                ),
                validator: AppState.validateTable,
                autovalidateMode: AutovalidateMode.onUserInteraction,
              ),
            ],
            if (type == OrderType.takeaway) ...[
              const SizedBox(height: 14),
              _PickupTime(
                at: pickupAt,
                onPick: onPickTime,
                onClear: onClearTime,
              ),
            ],
            const SizedBox(height: 14),
            TextFormField(
              controller: note,
              maxLength: AppState.maxNoteLength,
              maxLines: 2,
              minLines: 1,
              inputFormatters: [
                LengthLimitingTextInputFormatter(AppState.maxNoteLength),
              ],
              decoration: const InputDecoration(
                labelText: 'Sipariş notu (isteğe bağlı)',
                hintText: 'Ör. az şekerli olsun',
                prefixIcon: Icon(Icons.edit_note_rounded),
              ),
            ),
            const SizedBox(height: 8),
            if (state.rewardDiscount > 0) ...[
              Material(
                color: const Color(0xFFFFF4D6),
                borderRadius: BorderRadius.circular(16),
                clipBehavior: Clip.antiAlias,
                child: SwitchListTile(
                  value: state.redeemReward,
                  onChanged: (v) => state.redeemReward = v,
                  secondary: Icon(Icons.redeem_rounded, color: Brand.ink),
                  title: Text(
                    'Hediye orta boy kahveni kullan',
                    style: TextStyle(
                      color: Brand.ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Text(
                    '−${formatPrice(state.rewardDiscount)} · ödeme ekranında geçerli',
                    style: const TextStyle(color: Colors.black54),
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
            if (state.beansForCart > 0)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  children: [
                    Icon(Icons.eco_rounded, size: 18, color: Brand.red),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Bu siparişle +${state.beansForCart} çekirdek kazanacaksın',
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),
            const Divider(),
            const SizedBox(height: 12),
            if (state.redeemReward)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Hediye kahve',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    Text(
                      '−${formatPrice(state.rewardDiscount)}',
                      style: theme.textTheme.titleSmall,
                    ),
                  ],
                ),
              ),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Toplam ($count ürün) · KDV dahil',
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
                Text(
                  formatPrice(state.cartPayable),
                  style: theme.textTheme.headlineSmall,
                ),
              ],
            ),
            const SizedBox(height: 4),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: submitting ? null : onSubmit,
              child: submitting
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    )
                  : const Text('Siparişi ver'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Gel-al için isteğe bağlı teslim saati seçimi.
class _PickupTime extends StatelessWidget {
  const _PickupTime({
    required this.at,
    required this.onPick,
    required this.onClear,
  });
  final DateTime? at;
  final VoidCallback onPick;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final picked = at;
    return Material(
      color: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPick,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
          child: Row(
            children: [
              Icon(Icons.schedule_rounded, color: scheme.onSurfaceVariant),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Teslim alma saati (isteğe bağlı)',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      picked == null
                          ? 'Hazır olunca'
                          : 'Saat ${formatClock(picked)}',
                      style: theme.textTheme.titleMedium,
                    ),
                  ],
                ),
              ),
              if (picked != null)
                IconButton(
                  tooltip: 'Teslim saatini kaldır',
                  onPressed: onClear,
                  icon: const Icon(Icons.close_rounded),
                )
              else
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8),
                  child: Text(
                    'Saat seç',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
