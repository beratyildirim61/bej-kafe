import 'dart:async';

import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../state/online_payment.dart';

/// PayTR'nin güvenli ödeme sayfasını açar. Kart bilgisi yalnızca PayTR'nin
/// sayfasına girilir; uygulama görmez. Sonuç sunucudaki ödeme belgesinden
/// (PayTR bildirimiyle güncellenir) okunur: `true` ödendi, `false` başarısız,
/// `null` vazgeçildi ya da doğrulanamadı.
class PaytrCheckoutScreen extends StatefulWidget {
  const PaytrCheckoutScreen({
    super.key,
    required this.session,
    required this.payments,
  });

  final PaymentSession session;
  final OnlinePayments payments;

  @override
  State<PaytrCheckoutScreen> createState() => _PaytrCheckoutScreenState();
}

class _PaytrCheckoutScreenState extends State<PaytrCheckoutScreen> {
  WebViewController? _web;
  StreamSubscription<PaymentStatus>? _sub;
  Timer? _timeout;
  bool _returned = false;
  bool _loading = true;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _sub = widget.payments.watch(widget.session.oid).listen((s) {
      if (s == PaymentStatus.success) _finish(true);
      if (s == PaymentStatus.failed) _finish(false);
    });
    // Testlerde WebView altyapısı yoktur; ödeme durumu yine dinlenir.
    if (WebViewPlatform.instance != null) {
      _web = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setNavigationDelegate(
          NavigationDelegate(
            onPageFinished: (_) {
              if (mounted) setState(() => _loading = false);
            },
            onNavigationRequest: (r) {
              final s = widget.session;
              if (r.url.startsWith(s.okUrl) || r.url.startsWith(s.failUrl)) {
                _onReturned();
                return NavigationDecision.prevent;
              }
              // Yalnızca https sayfalar (PayTR ve bankanın 3D Secure ekranı).
              return r.url.startsWith('https://')
                  ? NavigationDecision.navigate
                  : NavigationDecision.prevent;
            },
          ),
        )
        ..loadRequest(widget.session.url);
    }
  }

  /// PayTR ödeme sonrası yönlendirdi; kesin sonuç sunucu bildirimindedir.
  void _onReturned() {
    if (_returned || !mounted) return;
    setState(() => _returned = true);
    _timeout = Timer(const Duration(seconds: 60), () => _finish(null));
  }

  void _finish(bool? paid) {
    if (_done || !mounted) return;
    _done = true;
    Navigator.of(context).pop(paid);
  }

  Future<void> _close() async {
    if (_returned) return;
    final leave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ödemeden çık?'),
        content: const Text('Ödeme tamamlanmadıysa siparişin oluşturulmaz.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Devam et'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Çık'),
          ),
        ],
      ),
    );
    if (leave == true) _finish(null);
  }

  @override
  void dispose() {
    _sub?.cancel();
    _timeout?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final web = _web;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: 'Kapat',
            onPressed: _close,
            icon: const Icon(Icons.close_rounded),
          ),
          title: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.lock_rounded, size: 18),
              SizedBox(width: 6),
              Text('Güvenli ödeme'),
            ],
          ),
        ),
        body: Stack(
          children: [
            if (web != null && !_returned) WebViewWidget(controller: web),
            if (_returned || web == null)
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const CircularProgressIndicator(),
                      const SizedBox(height: 16),
                      Text(
                        'Ödeme doğrulanıyor…',
                        style: theme.textTheme.titleMedium,
                      ),
                    ],
                  ),
                ),
              )
            else if (_loading)
              const LinearProgressIndicator(),
          ],
        ),
      ),
    );
  }
}
