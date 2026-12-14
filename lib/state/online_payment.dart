import 'dart:async';

import 'app_state.dart';

/// Başlatılmış bir online ödeme oturumu.
class PaymentSession {
  const PaymentSession({
    required this.oid,
    required this.url,
    required this.total,
    required this.okUrl,
    required this.failUrl,
  });

  final String oid;
  final Uri url;
  final int total;
  final String okUrl;
  final String failUrl;
}

enum PaymentStatus { pending, success, failed }

/// Online ödeme sağlayıcısı arayüzü.
abstract class OnlinePayments {
  Future<PaymentSession> start({
    required List<CartLine> lines,
    required OrderType type,
    int? table,
    String note,
  });

  Stream<PaymentStatus> watch(String oid);
}

/// Sepet satırını seçim bilgisine çevirir.
Map<String, Object?> cartItemJson(CartLine l) => {
  'productId': l.product.id,
  'size': l.size.name,
  'milkId': l.milk?.id,
  'extraIds': l.extras.toList(),
  'quantity': l.quantity,
};

/// Yerel/demo online ödeme sağlayıcısı.
class FakePayments implements OnlinePayments {
  FakePayments({this.result = PaymentStatus.success});
  PaymentStatus result;
  final started = <List<Map<String, Object?>>>[];

  @override
  Future<PaymentSession> start({
    required List<CartLine> lines,
    required OrderType type,
    int? table,
    String note = '',
  }) async {
    started.add([for (final l in lines) cartItemJson(l)]);
    return PaymentSession(
      oid: 'TS${started.length}',
      url: Uri.parse('https://example.com/odeme'),
      total: lines.fold(0, (s, l) => s + l.total),
      okUrl: 'https://example.com/ok',
      failUrl: 'https://example.com/fail',
    );
  }

  @override
  Stream<PaymentStatus> watch(String oid) => Stream.value(result);
}
