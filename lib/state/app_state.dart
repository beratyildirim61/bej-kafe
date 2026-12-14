import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart' show ThemeMode;
import 'package:flutter/widgets.dart';

import '../data/cafe_themes.dart';
import '../data/campaign.dart';
import '../data/menu.dart';
import 'backend.dart';
import 'image_compressor.dart';
import 'online_payment.dart';

export '../data/campaign.dart';
export 'backend.dart';
export 'online_payment.dart';

enum DrinkSize {
  small('Küçük boy'),
  normal('Orta boy'),
  large('Büyük boy');

  const DrinkSize(this.label);
  final String label;
}

const smallSizeDiscount = 15;

enum OrderType { table, takeaway }

/// Ödeme yöntemleri. [online] PayTR ile (functions/ klasöründeki sunucu
/// fonksiyonları); [beans] biriken kahve çekirdeği kuponuyla ödenir.
enum PaymentMethod {
  cash('Nakit', 'Siparişin gelince nakit öde', true),
  card('Kredi / banka kartı', 'Temassız veya POS cihazıyla öde', true),
  beans('Kahve çekirdeği ile öde', 'Biriktirdiğin 5 çekirdek kuponunla öde', true),
  online('Online ödeme', 'Kredi/banka kartınla PayTR güvenli ödeme', true);

  const PaymentMethod(this.label, this.description, this.available);
  final String label;
  final String description;
  final bool available;
}

/// Sepetteki bir satır: ürün + seçilen boy/ekstralar + adet.
class CartLine {
  CartLine({
    required this.product,
    this.size = DrinkSize.normal,
    this.selectedSize,
    this.milk,
    Set<String>? extras,
    this.quantity = 1,
  }) : extras = Set.unmodifiable(extras ?? const <String>{});

  /// Admin fiyatı değiştirirse güncel ürünle değiştirilir.
  Product product;
  final DrinkSize size;

  /// Özel boyut seçeneği (varsa [size] yerine bunun adı ve fiyatı kullanılır).
  final SizeOption? selectedSize;
  final Extra? milk;
  final Set<String> extras;
  int quantity;

  String get effectiveSizeName => selectedSize?.name ?? size.label;

  /// Aynı seçimlere sahip satırlar birleştirilir.
  String get key {
    final e = extras.toList()..sort();
    final sizeKey = selectedSize?.name ?? size.name;
    return '${product.id}|$sizeKey|${milk?.id ?? '-'}|${e.join(',')}';
  }

  /// Ekstralar hariç seçilen boyun temel fiyatı.
  int get baseSizePrice {
    if (selectedSize != null) {
      // Ürün fiyatı güncellendiyse aynı adlı güncel boy fiyatını bul.
      final live = product.availableSizes
          .where((s) => s.name == selectedSize!.name)
          .firstOrNull;
      return live?.price ?? selectedSize!.price;
    }
    return switch (size) {
      DrinkSize.small =>
        product.price > smallSizeDiscount + 10
            ? product.price - smallSizeDiscount
            : product.price,
      DrinkSize.normal => product.price,
      DrinkSize.large =>
        product.largePrice ?? product.price + largeSizeSurcharge,
    };
  }

  int get unitPrice {
    var price = baseSizePrice;
    price += milk?.price ?? 0;
    for (final x in product.options) {
      if (extras.contains(x.id)) price += x.price;
    }
    return price;
  }

  int get total => unitPrice * quantity;

  String get summary {
    final parts = <String>[];
    if (selectedSize != null) {
      if (product.availableSizes.length > 1) parts.add(selectedSize!.name);
    } else {
      if (size == DrinkSize.small) parts.add('Küçük boy');
      if (size == DrinkSize.large) parts.add('Büyük boy');
      if (product.largePrice != null && size == DrinkSize.normal) {
        parts.add('Orta boy');
      }
    }
    if (milk != null && milk!.price > 0) parts.add(milk!.name);
    for (final x in product.options) {
      if (extras.contains(x.id)) parts.add(x.name);
    }
    return parts.join(' · ');
  }
}

String formatClock(DateTime d) =>
    '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

class PlacedOrder {
  PlacedOrder({
    required this.number,
    required this.lines,
    required this.type,
    required this.table,
    required this.note,
    required this.createdAt,
    required this.payment,
    this.pickupAt,
    this.discount = 0,
    this.paymentRef,
  });

  final int number;
  final List<CartLine> lines;
  final OrderType type;
  final int? table;
  final String note;
  final DateTime createdAt;
  final PaymentMethod payment;

  /// Hediye kahve indirimi (TL).
  final int discount;

  /// Online ödemede PayTR sipariş numarası.
  final String? paymentRef;

  /// Gel-al siparişinde müşterinin seçtiği teslim saati (isteğe bağlı).
  final DateTime? pickupAt;

  /// "Masa 5", "Gel-al" ya da "Gel-al · 14:30".
  String get deliveryLabel => type == OrderType.table
      ? 'Masa $table'
      : pickupAt == null
      ? 'Gel-al'
      : 'Gel-al · ${formatClock(pickupAt!)}';

  int get subtotal => lines.fold(0, (s, l) => s + l.total);
  int get total => subtotal - discount;
  int get itemCount => lines.fold(0, (s, l) => s + l.quantity);
}

/// Uygulamanın tüm durumu (sepet, favoriler, siparişler, oturum, menü).
///
/// Oturum (Firebase Auth) ve admin'in eklediği ürünler (Firestore) sunucudan
/// [Backend] üzerinden gelir; sepet ve siparişler şimdilik cihazda tutulur.
class AppState extends ChangeNotifier {
  AppState({Backend? backend, OnlinePayments? payments, this.loginHint})
    : _backend = backend ?? FakeBackend(),
      payments = payments ?? FakePayments() {
    _subs.add(
      _backend.userChanges().listen((u) {
        _user = u;
        _authReady = true;
        notifyListeners();
      }),
    );
    _subs.add(
      _backend.customProducts().listen(
        (list) {
          _customProducts
            ..clear()
            ..addAll(list);
          _productsChanged();
        },
        onError:
            (_) {}, // Bağlantı hatasında sabit menü kullanılmaya devam eder.
      ),
    );
    _subs.add(
      _backend.categoryNames().listen((names) {
        categoryNameOverrides
          ..clear()
          ..addAll(names);
        notifyListeners();
      }, onError: (_) {}),
    );
    _subs.add(
      _backend.imageIndex().listen((index) {
        _imageVersions
          ..clear()
          ..addAll(index);
        _imageCache.removeWhere((k, _) => !index.containsKey(k));
        notifyListeners();
      }, onError: (_) {}),
    );
    _subs.add(
      _backend.productEdits().listen((edits) {
        _edits
          ..clear()
          ..addAll(edits);
        _productsChanged();
      }, onError: (_) {}),
    );
    _subs.add(
      _backend.campaigns().listen((list) {
        _campaigns
          ..clear()
          ..addAll(list);
        notifyListeners();
      }, onError: (_) {}),
    );
    _subs.add(
      _backend.notifications().listen((list) {
        _notifications
          ..clear()
          ..addAll(list);
        notifyListeners();
      }, onError: (_) {}),
    );
    _subs.add(
      _backend.savedNotifications().listen((list) {
        _savedNotifications
          ..clear()
          ..addAll(list);
        notifyListeners();
      }, onError: (_) {}),
    );
    _subs.add(
      _backend.customCategories().listen((list) {
        customCategories
          ..clear()
          ..addAll(list);
        _productsChanged();
      }, onError: (_) {}),
    );
    _subs.add(
      _backend.hiddenCategories().listen((hidden) {
        hiddenCategoryIds
          ..clear()
          ..addAll(hidden);
        _productsChanged();
      }, onError: (_) {}),
    );
    _subs.add(
      _backend.rewardRules().listen((rules) {
        _rewardRules = rules;
        notifyListeners();
      }, onError: (_) {}),
    );
  }

  static const maxQuantity = 20;

  /// Profil > Görünüm ayarı.
  final themeMode = ValueNotifier(ThemeMode.system);

  /// Aktif kafe markası (Bej).
  final ValueNotifier<CafeBrand> brand = ValueNotifier(activeCafeBrand);

  CafeBrand get currentBrand => brand.value;

  void selectBrand(CafeBrand next) {
    if (brand.value.id == next.id) return;
    activeCafeBrand = next;
    brand.value = next;
    _cart.clear();
    _redeem = false;
    _productsChanged();
  }

  static const maxNoteLength = 200;

  final Backend _backend;

  /// Online ödeme sağlayıcısı (PayTR).
  final OnlinePayments payments;
  final List<StreamSubscription<Object?>> _subs = [];

  final List<Product> _customProducts = [];
  final Map<String, ProductEdit> _edits = {};
  final List<Campaign> _campaigns = List.of(starterCampaigns);
  final List<AppNotification> _notifications = [];
  final List<SavedNotification> _savedNotifications = List.of(
    starterSavedNotifications,
  );
  final Set<String> _readNotificationIds = {};

  List<Campaign> get campaigns => List.unmodifiable(_campaigns);
  List<AppNotification> get notifications => List.unmodifiable(_notifications);
  List<SavedNotification> get savedNotifications =>
      List.unmodifiable(_savedNotifications);
  int get unreadNotificationCount =>
      _notifications.where((n) => !_readNotificationIds.contains(n.id)).length;

  void markAllNotificationsRead() {
    var changed = false;
    for (final n in _notifications) {
      if (_readNotificationIds.add(n.id)) changed = true;
    }
    if (changed) notifyListeners();
  }

  /// Ürün listesi değişti: silinen ürünler sepetten çıkar, fiyatı değişenler
  /// güncellenir.
  void _productsChanged() {
    final byId = {for (final p in allProducts) p.id: p};
    _cart.removeWhere((l) => !byId.containsKey(l.product.id));
    for (final l in _cart) {
      l.product = byId[l.product.id]!;
    }
    notifyListeners();
  }

  BackendUser? _user;
  bool _authReady = false;

  final List<CartLine> _cart = [];
  final Set<String> _favorites = {};
  final List<PlacedOrder> _orders = [];
  int _nextOrderNumber = 101;

  // ------------------------------------------------ Çekirdek kampanyası

  /// Her [beansPerReward] çekirdeğe 1 orta boy kahve hediye.
  static const beansPerReward = 5;

  /// Çekirdek kazandıran ve hediye olarak alınabilen kahve/içecek kategorileri.
  static bool isCoffee(Product p) => p.category.customizable;

  int _beans = 0;
  int _freeCoffees = 0;
  bool _redeem = false;

  /// Admin tarafından seçilen kuponla alınabilir ürün kuralları:
  /// ürün kimliği → izin verilen boy adları (kahve/içecekler için ayrı ayrı).
  /// null ise varsayılan olarak tüm özelleştirilebilir kahveler (Küçük + Orta boy).
  Map<String, Set<String>>? _rewardRules;

  static const _defaultRewardSizes = {DrinkSize.small, DrinkSize.normal};
  static const _defaultRewardSizeNames = {'small', 'normal'};

  Map<String, Set<String>> _effectiveRewardRules() {
    if (_rewardRules != null) {
      return {for (final e in _rewardRules!.entries) e.key: Set.of(e.value)};
    }
    return {
      for (final p in allProducts)
        if (isCoffee(p)) p.id: Set.of(_defaultRewardSizeNames),
    };
  }

  /// Bir ürün kahve çekirdeği kuponuyla alınabilir mi?
  bool isRewardEligible(Product p) => _rewardRules == null
      ? isCoffee(p)
      : _rewardRules!.containsKey(p.id);

  static String _normalizeSizeToken(String token) => switch (token) {
    'small' => 'Küçük boy',
    'normal' => 'Orta boy',
    'large' => 'Büyük boy',
    _ => token,
  };

  Set<String> _defaultAllowedSizeNamesFor(Product p) {
    final sizes = p.availableSizes;
    if (sizes.length <= 1) return {for (final s in sizes) s.name};
    // Varsayılan: ilk 2 boy (ör. Küçük boy, Orta boy).
    return {for (final s in sizes.take(2)) s.name};
  }

  /// Seçili bir ürün için kuponla izin verilen boyut adları.
  Set<String> rewardSizeNamesFor(Product p) {
    if (!isRewardEligible(p)) return const {};
    final sizes = p.availableSizes;
    if (sizes.length <= 1) return {for (final s in sizes) s.name};
    final raw = _rewardRules?[p.id];
    if (raw == null || raw.isEmpty) return _defaultAllowedSizeNamesFor(p);
    final normalized = {for (final t in raw) _normalizeSizeToken(t)};
    final valid = {
      for (final s in sizes)
        if (normalized.contains(s.name)) s.name,
    };
    return valid.isEmpty ? _defaultAllowedSizeNamesFor(p) : valid;
  }

  /// Seçili bir ürün için kuponla izin verilen [DrinkSize] değerleri.
  Set<DrinkSize> rewardSizesFor(Product p) {
    final names = rewardSizeNamesFor(p);
    return {
      for (final s in DrinkSize.values)
        if (names.contains(s.label)) s,
    };
  }

  /// Sepetteki bir satır (ürün + seçilen boy) kuponla alınabilir mi?
  bool isRewardLineEligible(CartLine line) {
    if (!isRewardEligible(line.product)) return false;
    if (line.product.availableSizes.length <= 1) return true;
    return rewardSizeNamesFor(line.product).contains(line.effectiveSizeName);
  }

  /// Aktif menüde kuponla alınabilir tüm ürün kimlikleri.
  Set<String> get rewardEligibleProductIds => {
    for (final p in allProducts)
      if (isRewardEligible(p)) p.id,
  };

  Future<String?> _saveRewardRules(Map<String, Set<String>> next) async {
    final err = await _run(() => _backend.setRewardRules(next));
    if (err == null) {
      _rewardRules = {for (final e in next.entries) e.key: Set.of(e.value)};
      notifyListeners();
    }
    return err;
  }

  /// Admin panelinden bir ürünün kuponla alınabilirliğini aç/kapat.
  Future<String?> toggleRewardProduct(Product p) async {
    if (!isAdmin) return 'Bu işlem için admin girişi gerekli';
    final next = _effectiveRewardRules();
    if (next.containsKey(p.id)) {
      next.remove(p.id);
    } else {
      next[p.id] = _defaultAllowedSizeNamesFor(p);
    }
    return _saveRewardRules(next);
  }

  /// Admin panelinden herhangi bir ürünün belirli bir boyunu (ör. "Küçük boy",
  /// "Orta boy", "2 Kişilik") kuponla alınabilir olarak aç/kapat.
  Future<String?> toggleRewardProductSizeName(
    Product p,
    String sizeName,
  ) async {
    if (!isAdmin) return 'Bu işlem için admin girişi gerekli';
    final next = _effectiveRewardRules();
    final current = Set<String>.of(rewardSizeNamesFor(p));
    if (current.contains(sizeName)) {
      if (current.length <= 1) return 'Bu ürün için en az bir boy seçili kalmalı';
      current.remove(sizeName);
    } else {
      current.add(sizeName);
    }
    next[p.id] = current;
    return _saveRewardRules(next);
  }

  /// Admin panelinden belirli bir kahve için belirli bir boyu (Küçük/Orta/Büyük) aç/kapat.
  Future<String?> toggleRewardProductSize(Product p, DrinkSize size) =>
      toggleRewardProductSizeName(p, size.label);

  /// Admin panelinden kuponla alınabilir ürün listesini toplu günceller.
  Future<String?> setRewardProductIds(Set<String> ids) async {
    if (!isAdmin) return 'Bu işlem için admin girişi gerekli';
    final prev = _effectiveRewardRules();
    final byId = {for (final p in allProducts) p.id: p};
    final next = <String, Set<String>>{};
    for (final id in ids) {
      final p = byId[id];
      if (p == null) continue;
      next[id] = p.category.customizable
          ? (prev[id] != null && prev[id]!.isNotEmpty
                ? Set.of(prev[id]!)
                : Set.of(_defaultRewardSizeNames))
          : <String>{};
    }
    return _saveRewardRules(next);
  }

  /// Bir sonraki hediyeye doğru biriken çekirdek (0–4).
  int get beans => _beans;

  /// Kullanılmamış hediye kahve sayısı.
  int get freeCoffees => _freeCoffees;

  /// Sepette hediye kahve kullanılıyor mu?
  bool get redeemReward => _redeem && rewardDiscount > 0;

  set redeemReward(bool v) {
    _redeem = v;
    notifyListeners();
  }

  /// Hediye uygulanırsa düşülecek tutar: sepetteki kuponla alınabilir en pahalı
  /// ürünün (ve kahveyse izin verilen boyunun) temel fiyatı; ekstralar ücretlidir.
  int get rewardDiscount {
    if (_freeCoffees <= 0) return 0;
    var best = 0;
    for (final l in _cart) {
      if (isRewardLineEligible(l) && l.baseSizePrice > best) {
        best = l.baseSizePrice;
      }
    }
    return best;
  }

  /// Bu sepet sipariş edilirse kazanılacak çekirdek.
  int get beansForCart {
    final n = _cart
        .where((l) => isCoffee(l.product))
        .fold(0, (s, l) => s + l.quantity);
    return redeemReward ? n - 1 : n;
  }

  /// Ödenecek tutar (hediye düşülmüş).
  int get cartPayable => cartTotal - (redeemReward ? rewardDiscount : 0);

  List<CartLine> get cart => List.unmodifiable(_cart);
  List<PlacedOrder> get orders => List.unmodifiable(_orders.reversed);
  int get cartCount => _cart.fold(0, (s, l) => s + l.quantity);
  int get cartTotal => _cart.fold(0, (s, l) => s + l.total);

  bool isFavorite(Product p) => _favorites.contains(p.id);
  List<Product> get favorites =>
      allProducts.where((p) => _favorites.contains(p.id)).toList();

  /// Menüdeki sabit ürünler + admin'in eklediği ürünler.
  /// Admin düzenlemeleri uygulanmış ve silinen kategoriler hariç tutulmuş haliyle.
  List<Product> get allProducts {
    final activeIds = {for (final c in categories) c.id};
    return [
      for (final p in [...products, ..._customProducts])
        if (activeIds.contains(p.categoryId))
          if (_edits[p.id] case final e?) p.withEdit(e) else p,
    ];
  }

  void toggleFavorite(Product p) {
    if (!_favorites.remove(p.id)) _favorites.add(p.id);
    notifyListeners();
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    themeMode.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------- Oturum

  /// Firebase oturum bilgisi ilk kez geldi mi (açılışta yükleniyor göstermek için).
  bool get authReady => _authReady;
  BackendUser? get user => _user;
  bool get isAdmin => _user?.isAdmin ?? false;

  Future<String?> _run(Future<void> Function() action) async {
    try {
      await action();
      return null;
    } on BackendError catch (e) {
      return e.message;
    } on Object {
      return 'Beklenmeyen bir hata oluştu, lütfen tekrar deneyin';
    }
  }

  /// Türkiye numaralarını +905xxxxxxxxx biçimine çevirir ("0532 123 45 67",
  /// "532…", "+90…" kabul edilir); başka ülke için + ile yazılmalı.
  /// Geçersizse null.
  static String? normalizePhone(String input) {
    final t = input.trim();
    final digits = t.replaceAll(RegExp(r'[\s\-().]'), '');
    if (digits.startsWith('+')) {
      final d = digits.substring(1);
      if (!RegExp(r'^[1-9]\d{7,14}$').hasMatch(d)) return null;
      if (d.startsWith('90') && !RegExp(r'^905\d{9}$').hasMatch(d)) {
        return null;
      }
      return '+$d';
    }
    if (!RegExp(r'^\d+$').hasMatch(digits)) return null;
    final local = switch (digits.length) {
      10 => digits,
      11 when digits.startsWith('0') => digits.substring(1),
      12 when digits.startsWith('90') => digits.substring(2),
      _ => null,
    };
    if (local == null || !local.startsWith('5')) return null;
    return '+90$local';
  }

  static String? validatePhone(String? v) {
    if ((v ?? '').trim().isEmpty) return 'Telefon numaranı gir';
    return normalizePhone(v!) == null
        ? 'Geçerli bir cep telefonu gir (ör. 0532 123 45 67)'
        : null;
  }

  /// "+905321234567" → "0532 123 45 67".
  static String formatPhone(String e164) {
    final m = RegExp(r'^\+90(5\d{2})(\d{3})(\d{2})(\d{2})$').firstMatch(e164);
    return m == null ? e164 : '0${m[1]} ${m[2]} ${m[3]} ${m[4]}';
  }

  /// Giriş ekranında gösterilecek isteğe bağlı not.
  final String? loginHint;

  /// Telefon numarası veya SMS istemeden tek tıkla doğrudan giriş yapar.
  Future<String?> quickSignIn({required bool admin}) async {
    final err = await _run(
      () => _backend.signIn(
        '',
        admin: admin,
        name: admin ? 'Admin' : 'Müşteri',
      ),
    );
    if (err == null) {
      // Stream mikro-görevi beklenmeden anında hazır olsun.
      _user ??= BackendUser(
        uid: admin ? 'u_admin' : 'u_customer',
        phone: '',
        name: admin ? 'Admin' : 'Müşteri',
        isAdmin: admin,
      );
      _authReady = true;
      notifyListeners();
    }
    return err;
  }

  /// Telefon numarasıyla SMS doğrulaması olmadan doğrudan giriş yapar.
  /// Hata mesajı döner; başarılıysa null.
  Future<String?> signIn(String phone, {bool admin = false}) async {
    final normalized = normalizePhone(phone);
    if (normalized == null) return validatePhone(phone);
    return _run(() => _backend.signIn(normalized, admin: admin));
  }

  Future<void> logout() => _backend.signOut();

  // ------------------------------------------------------ Admin: ürünler

  /// Hata mesajı döner; başarılıysa null.
  Future<String?> addProduct({
    required String categoryId,
    required String name,
    required int price,
    List<(String, int)> extras = const [],
    List<(String, int)> sizes = const [],
  }) async {
    if (!isAdmin) return 'Bu işlem için admin girişi gerekli';
    if (!categories.any((c) => c.id == categoryId)) return 'Geçersiz kategori';
    final nameErr = validateProductName(name);
    if (nameErr != null) return nameErr;
    final sizeList = <SizeOption>[];
    final sizesErr = _buildSizes(sizes, sizeList);
    if (sizesErr != null) return sizesErr;
    final effectivePrice = sizeList.isNotEmpty ? sizeList.first.price : price;
    if (effectivePrice < 1 || effectivePrice > maxPrice) return 'Geçersiz fiyat';
    final clean = name.trim();
    final exists = _nameTaken(categoryId, clean);
    if (exists) return 'Bu kategoride aynı adlı bir ürün var';
    final list = <Extra>[];
    final extrasErr = _buildExtras(extras, list);
    if (extrasErr != null) return extrasErr;
    return _run(
      () => _backend.addProduct(
        Product(
          categoryId,
          clean,
          effectivePrice,
          extras: list,
          sizes: sizeList,
          custom: true,
        ),
      ),
    );
  }

  /// Kategori adını değiştirir; [name] boşsa ya da özgün adla aynıysa
  /// özgün ada döner. Hata mesajı döner; başarılıysa null.
  Future<String?> renameCategory(String categoryId, String name) async {
    if (!isAdmin) return 'Bu işlem için admin girişi gerekli';
    final c = categories.where((c) => c.id == categoryId).firstOrNull;
    if (c == null) return 'Geçersiz kategori';
    final clean = name.trim();
    if (clean.isEmpty || clean == c.defaultName) {
      return _run(() => _backend.renameCategory(categoryId, null));
    }
    final err = validateCategoryName(clean);
    if (err != null) return err;
    return _run(() => _backend.renameCategory(categoryId, clean));
  }

  /// Admin panelinden yeni menü kategorisi ekler.
  Future<String?> addCategory({
    required String name,
    String tagline = '',
    String iconKey = 'coffee',
    bool customizable = false,
  }) async {
    if (!isAdmin) return 'Bu işlem için admin girişi gerekli';
    final err = validateCategoryName(name);
    if (err != null) return err;
    final cleanName = name.trim();
    final cleanTagline = tagline.trim().isEmpty
        ? 'Özel menü seçkisi'
        : tagline.trim();
    final id = 'cat_${DateTime.now().microsecondsSinceEpoch}';
    final category = Category(
      id: id,
      name: cleanName,
      tagline: cleanTagline,
      icon: categoryIconForKey(iconKey),
      customizable: customizable,
      custom: true,
      iconKey: iconKey,
    );
    return _run(() => _backend.addCategory(category));
  }

  /// Admin panelinden menü kategorisi siler (en az 1 kategori kalmalıdır).
  Future<String?> deleteCategory(String categoryId) async {
    if (!isAdmin) return 'Bu işlem için admin girişi gerekli';
    if (!categories.any((c) => c.id == categoryId)) return 'Geçersiz kategori';
    if (categories.length <= 1) return 'En az bir menü kategorisi kalmalı';
    return _run(() => _backend.deleteCategory(categoryId));
  }

  /// Ürünün fiyatını, (varsa) büyük boy fiyatını ve ekstralarını değiştirir.
  /// Hata mesajı döner; başarılıysa null.
  /// Kategoride bu adla (görünen ya da özgün) başka bir ürün var mı?
  bool _nameTaken(String categoryId, String name, {String? exceptId}) {
    final n = name.toLowerCase();
    return productsIn(categoryId, allProducts).any(
      (p) =>
          p.id != exceptId &&
          (p.name.toLowerCase() == n || p.defaultName.toLowerCase() == n),
    );
  }

  /// [name] verilirse ürünün adı da değişir (özgün adla aynıysa özgün ada
  /// döner).
  Future<String?> editProduct(
    Product product, {
    required int price,
    int? largePrice,
    List<(String, int)> extras = const [],
    List<(String, int)> sizes = const [],
    String? name,
  }) async {
    if (!isAdmin) return 'Bu işlem için admin girişi gerekli';
    if (!allProducts.any((p) => p.id == product.id)) return 'Ürün bulunamadı';
    String? newName;
    if (name != null) {
      final nameErr = validateProductName(name);
      if (nameErr != null) return nameErr;
      final clean = name.trim();
      if (clean != product.defaultName) {
        if (_nameTaken(product.categoryId, clean, exceptId: product.id)) {
          return 'Bu kategoride aynı adlı bir ürün var';
        }
        newName = clean;
      }
    } else if (product.renamed) {
      newName = product.name; // Ad değiştirilmiyorsa mevcut ad korunur.
    }
    final sizeList = <SizeOption>[];
    final sizesErr = _buildSizes(sizes, sizeList);
    if (sizesErr != null) return sizesErr;
    final effectivePrice = sizeList.isNotEmpty ? sizeList.first.price : price;
    if (effectivePrice < 1 || effectivePrice > maxPrice) return 'Geçersiz fiyat';
    if (largePrice != null && (largePrice < 1 || largePrice > maxPrice)) {
      return 'Geçersiz büyük boy fiyatı';
    }
    final list = <Extra>[];
    final err = _buildExtras(extras, list);
    if (err != null) return err;
    return _run(
      () => _backend.editProduct(
        product.id,
        ProductEdit(
          price: effectivePrice,
          largePrice: product.largePrice == null ? null : largePrice,
          extras: list,
          sizes: sizeList,
          name: newName,
        ),
      ),
    );
  }

  static String? _buildSizes(
    List<(String, int)> sizes,
    List<SizeOption> out,
  ) {
    if (sizes.length > maxSizesPerProduct) {
      return 'En fazla $maxSizesPerProduct boy eklenebilir';
    }
    final seen = <String>{};
    for (final (rawName, price) in sizes) {
      final clean = rawName.trim();
      if (clean.isEmpty) return 'Boy adını gir';
      if (clean.length > 32) return 'Boy adı en fazla 32 karakter';
      if (price < 1 || price > maxPrice) return 'Geçersiz boy fiyatı';
      if (!seen.add(clean.toLowerCase())) return 'Aynı boy adı iki kez yazılmış';
      out.add(SizeOption(clean, price));
    }
    return null;
  }

  /// Ürünü özgün fiyat ve ekstralarına döndürür.
  Future<String?> resetProduct(Product product) async {
    if (!isAdmin) return 'Bu işlem için admin girişi gerekli';
    return _run(() => _backend.editProduct(product.id, null));
  }

  static String? _buildExtras(List<(String, int)> extras, List<Extra> out) {
    if (extras.length > maxExtrasPerProduct) {
      return 'En fazla $maxExtrasPerProduct ekstra eklenebilir';
    }
    final seen = <String>{};
    for (final (i, (n, p)) in extras.indexed) {
      final e = validateExtraName(n);
      if (e != null) return e;
      if (p < 0 || p > maxPrice) return 'Geçersiz ekstra fiyatı';
      if (!seen.add(n.trim().toLowerCase())) {
        return 'Aynı ekstra iki kez yazılmış';
      }
      out.add(Extra('x$i', n.trim(), p));
    }
    return null;
  }

  Future<String?> removeProduct(Product product) async {
    if (!isAdmin) return 'Bu işlem için admin girişi gerekli';
    if (!product.custom) return 'Menüdeki sabit ürünler silinemez';
    _favorites.remove(product.id);
    final key = productImageKey(product);
    return _run(() async {
      await _backend.deleteProduct(product);
      if (_imageVersions.containsKey(key)) await _backend.setImage(key, null);
    });
  }

  // ---------------------------------------------------------- Resimler

  final Map<String, int> _imageVersions = {};

  /// Anahtar → (sürüm, resim). Resim indirilirken null.
  final Map<String, (int, Uint8List?)> _imageCache = {};
  final Map<String, Uint8List> _justSaved = {};

  static String productImageKey(Product p) => 'p_${Uri.encodeComponent(p.id)}';
  static String categoryImageKey(String categoryId) => 'c_$categoryId';

  bool hasProductImage(Product p) =>
      _imageVersions.containsKey(productImageKey(p));
  bool hasCategoryImage(String categoryId) =>
      _imageVersions.containsKey(categoryImageKey(categoryId));

  /// Anahtarın resmi; henüz inmediyse indirmeyi başlatır ve null döner.
  Uint8List? _image(String key) {
    final v = _imageVersions[key];
    if (v == null) return null;
    final cached = _imageCache[key];
    if (cached != null && cached.$1 == v && cached.$2 != null) {
      return cached.$2;
    }
    final saved = _justSaved.remove(key);
    if (saved != null) {
      _imageCache[key] = (v, saved);
      return saved;
    }
    if (cached != null && cached.$1 == v) return null; // İniyor.
    _imageCache[key] = (v, null);
    _backend.loadImage(key).then((bytes) {
      if (_imageVersions[key] != v || bytes == null) return;
      _imageCache[key] = (v, bytes);
      notifyListeners();
    }, onError: (_) {});
    return cached?.$2; // Yenisi inene kadar eskisi görünür.
  }

  Uint8List? categoryImage(String categoryId) =>
      _image(categoryImageKey(categoryId));

  bool hasCampaignImage(Campaign c) =>
      _imageVersions.containsKey(campaignImageKey(c.id)) ||
      _justSaved.containsKey(campaignImageKey(c.id));

  Uint8List? campaignImage(Campaign c) => _image(campaignImageKey(c.id));

  /// Ürünün resmi; yoksa kategorisinin resmi.
  Uint8List? productImage(Product p) =>
      _image(productImageKey(p)) ?? categoryImage(p.categoryId);

  Future<String?> _setImage(String key, Uint8List? bytes) async {
    if (!isAdmin) return 'Bu işlem için admin girişi gerekli';
    Uint8List? payload = bytes;
    if (payload != null) {
      if (payload.length > 180 * 1024) {
        payload = await compressMenuImage(payload);
      }
      final err = validateImageBytes(payload);
      if (err != null) return err;
    }
    final err = await _run(() => _backend.setImage(key, payload));
    if (err == null && payload != null) {
      // Kaydedilen resim yeniden indirilmeden görünür.
      _justSaved[key] = payload;
      notifyListeners();
    }
    return err;
  }

  /// [bytes] null ise resim kaldırılır.
  Future<String?> setProductImage(Product p, Uint8List? bytes) =>
      _setImage(productImageKey(p), bytes);
  Future<String?> setCategoryImage(String categoryId, Uint8List? bytes) {
    if (!categories.any((c) => c.id == categoryId)) {
      return Future.value('Geçersiz kategori');
    }
    return _setImage(categoryImageKey(categoryId), bytes);
  }

  // ---------------------------------------------- Admin: kampanya & bildirim

  Future<String?> saveCampaign({
    String? existingId,
    required String title,
    required String subtitle,
    String badge = '',
    int colorIndex = 0,
    Uint8List? imageBytes,
    bool removeImage = false,
    bool sendNotification = false,
  }) async {
    if (!isAdmin) return 'Bu işlem için admin girişi gerekli';
    final cleanTitle = title.trim();
    final cleanSub = subtitle.trim();
    final hasImg =
        imageBytes != null ||
        (existingId != null &&
            !removeImage &&
            (_imageVersions.containsKey(campaignImageKey(existingId)) ||
                _justSaved.containsKey(campaignImageKey(existingId))));
    if (!hasImg && cleanTitle.isEmpty) {
      return 'Görsel yükle veya kampanya başlığı gir';
    }
    final cleanBadge = badge.trim();

    final prev = existingId == null
        ? null
        : _campaigns.where((c) => c.id == existingId).firstOrNull;
    final now = DateTime.now();
    final id = existingId ?? 'camp_${now.microsecondsSinceEpoch}';
    final campaign = Campaign(
      id: id,
      title: cleanTitle,
      subtitle: cleanSub,
      badge: cleanBadge,
      colorIndex: colorIndex,
      createdAt: prev?.createdAt ?? now,
      lastNotifiedAt: sendNotification ? now : prev?.lastNotifiedAt,
      notifyCount: (prev?.notifyCount ?? 0) + (sendNotification ? 1 : 0),
    );

    final err = await _run(() => _backend.saveCampaign(campaign));
    if (err != null) return err;

    if (imageBytes != null) {
      final imgErr = await _setImage(campaignImageKey(id), imageBytes);
      if (imgErr != null) return imgErr;
    } else if (removeImage) {
      await _setImage(campaignImageKey(id), null);
    }

    if (sendNotification) {
      final n = AppNotification(
        id: 'notif_${now.microsecondsSinceEpoch}',
        campaignId: id,
        title: cleanTitle.isEmpty ? 'Yeni kampanya!' : cleanTitle,
        body: cleanSub.isEmpty ? 'Yeni kampanyamızı incele.' : cleanSub,
        sentAt: now,
      );
      return _run(() => _backend.sendNotification(n));
    }
    return null;
  }

  /// Yeni telefon bildirimi şablonu kaydeder (istenirse hemen gönderir).
  Future<String?> saveNotificationTemplate({
    String? existingId,
    required String title,
    required String body,
    bool sendNow = false,
  }) async {
    if (!isAdmin) return 'Bu işlem için admin girişi gerekli';
    final cleanTitle = title.trim();
    final cleanBody = body.trim();
    if (cleanTitle.isEmpty) return 'Bildirim başlığı gir';
    if (cleanBody.isEmpty) return 'Bildirim mesajı gir';

    final prev = existingId == null
        ? null
        : _savedNotifications.where((n) => n.id == existingId).firstOrNull;
    final now = DateTime.now();
    final id = existingId ?? 'notif_tpl_${now.microsecondsSinceEpoch}';
    final template = SavedNotification(
      id: id,
      title: cleanTitle,
      body: cleanBody,
      createdAt: prev?.createdAt ?? now,
      lastSentAt: sendNow ? now : prev?.lastSentAt,
      sentCount: (prev?.sentCount ?? 0) + (sendNow ? 1 : 0),
    );
    final err = await _run(() => _backend.saveNotificationTemplate(template));
    if (err != null) return err;

    if (sendNow) {
      final notif = AppNotification(
        id: 'notif_${now.microsecondsSinceEpoch}',
        campaignId: id,
        title: cleanTitle,
        body: cleanBody,
        sentAt: now,
      );
      return _run(() => _backend.sendNotification(notif));
    }
    return null;
  }

  Future<String?> deleteNotificationTemplate(String id) async {
    if (!isAdmin) return 'Bu işlem için admin girişi gerekli';
    return _run(() => _backend.deleteNotificationTemplate(id));
  }

  /// Kayıtlı bir telefon bildirimini uygulamadakilere gönderir.
  Future<String?> sendSavedNotification(
    SavedNotification template, {
    String? title,
    String? body,
  }) async {
    if (!isAdmin) return 'Bu işlem için admin girişi gerekli';
    final cleanTitle = (title ?? template.title).trim();
    final cleanBody = (body ?? template.body).trim();
    if (cleanTitle.isEmpty) return 'Bildirim başlığı gir';
    if (cleanBody.isEmpty) return 'Bildirim mesajı gir';

    final now = DateTime.now();
    final notif = AppNotification(
      id: 'notif_${now.microsecondsSinceEpoch}',
      campaignId: template.id,
      title: cleanTitle,
      body: cleanBody,
      sentAt: now,
    );
    final err = await _run(() => _backend.sendNotification(notif));
    if (err != null) return err;

    final updated = template.copyWith(
      lastSentAt: now,
      sentCount: template.sentCount + 1,
    );
    return _run(() => _backend.saveNotificationTemplate(updated));
  }

  Future<String?> deleteCampaign(String campaignId) async {
    if (!isAdmin) return 'Bu işlem için admin girişi gerekli';
    _justSaved.remove(campaignImageKey(campaignId));
    return _run(() => _backend.deleteCampaign(campaignId));
  }

  /// Kayıtlı bir kampanya için uygulamadakilere bildirim gönderir.
  Future<String?> sendCampaignNotification(
    Campaign campaign, {
    String? title,
    String? body,
  }) async {
    if (!isAdmin) return 'Bu işlem için admin girişi gerekli';
    final cleanTitle = (title ?? campaign.title).trim();
    final cleanBody = (body ?? campaign.subtitle).trim();
    if (cleanTitle.isEmpty) return 'Bildirim başlığı gir';
    if (cleanBody.isEmpty) return 'Bildirim mesajı gir';

    final now = DateTime.now();
    final notif = AppNotification(
      id: 'notif_${now.microsecondsSinceEpoch}',
      campaignId: campaign.id,
      title: cleanTitle,
      body: cleanBody,
      sentAt: now,
    );
    final err = await _run(() => _backend.sendNotification(notif));
    if (err != null) return err;

    final updated = campaign.copyWith(
      lastNotifiedAt: now,
      notifyCount: campaign.notifyCount + 1,
    );
    return _run(() => _backend.saveCampaign(updated));
  }

  void addToCart(CartLine line) {
    final existing = _cart.where((l) => l.key == line.key).firstOrNull;
    if (existing != null) {
      existing.quantity = (existing.quantity + line.quantity).clamp(
        1,
        maxQuantity,
      );
    } else {
      line.quantity = line.quantity.clamp(1, maxQuantity);
      _cart.add(line);
    }
    notifyListeners();
  }

  void changeQuantity(CartLine line, int delta) {
    final q = line.quantity + delta;
    if (q <= 0) {
      _cart.remove(line);
    } else {
      line.quantity = q.clamp(1, maxQuantity);
    }
    notifyListeners();
  }

  void removeLine(CartLine line) {
    _cart.remove(line);
    notifyListeners();
  }

  /// En uzak seçilebilecek teslim saati.
  static const maxPickupAhead = Duration(hours: 12);

  /// Gel-al teslim saati doğrulaması: şimdiden sonra, en fazla 12 saat ileri.
  static String? validatePickup(DateTime? at, {DateTime? now}) {
    if (at == null) return null;
    final n = now ?? DateTime.now();
    if (at.isBefore(n)) return 'Geçmiş bir saat seçilemez';
    if (at.isAfter(n.add(maxPickupAhead))) {
      return 'En fazla 12 saat sonrası seçilebilir';
    }
    return null;
  }

  /// Masa numarası doğrulaması: 1–99 arası tam sayı.
  static String? validateTable(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Masa numaranızı girin';
    final n = int.tryParse(v);
    if (n == null || n < 1 || n > 99) return '1 ile 99 arasında bir sayı girin';
    return null;
  }

  PlacedOrder placeOrder({
    required OrderType type,
    int? table,
    String note = '',
    required PaymentMethod payment,
    DateTime? pickupAt,
    String? paymentRef,
  }) {
    if (_cart.isEmpty) throw StateError('Sepet boş');
    if (type == OrderType.table && validateTable(table?.toString()) != null) {
      throw ArgumentError('Geçersiz masa numarası');
    }
    if (type == OrderType.takeaway && validatePickup(pickupAt) != null) {
      throw ArgumentError('Geçersiz teslim saati');
    }
    if (!payment.available) {
      throw ArgumentError('Bu ödeme yöntemi henüz kullanılamıyor');
    }
    final redeem = redeemReward || payment == PaymentMethod.beans;
    if (payment == PaymentMethod.beans && (rewardDiscount <= 0 || cartTotal - rewardDiscount > 0)) {
      throw ArgumentError('Ekstra tutar için diğer ödeme seçeneklerinden birini seçin');
    }
    final discount = redeem ? rewardDiscount : 0;
    final earned = beansForCart;
    final cleanNote = note
        .replaceAll(RegExp(r'[\u0000-\u001F\u007F]'), ' ')
        .trim();
    final order = PlacedOrder(
      number: _nextOrderNumber++,
      lines: List.of(_cart),
      type: type,
      table: type == OrderType.table ? table : null,
      note: cleanNote.length > maxNoteLength
          ? cleanNote.substring(0, maxNoteLength)
          : cleanNote,
      createdAt: DateTime.now(),
      payment: payment,
      pickupAt: type == OrderType.takeaway ? pickupAt : null,
      discount: discount,
      paymentRef: paymentRef,
    );
    _orders.add(order);
    _cart.clear();
    if (redeem) _freeCoffees--;
    _redeem = false;
    _beans += earned;
    _freeCoffees += _beans ~/ beansPerReward;
    _beans %= beansPerReward;
    notifyListeners();
    return order;
  }
}

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
    : super(notifier: state);

  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;

  static AppState read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
