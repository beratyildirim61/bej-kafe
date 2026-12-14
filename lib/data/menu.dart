import 'package:flutter/material.dart';

import 'cafe_themes.dart';

/// Aktif seçili kafe markası. [AppState.selectBrand] ile güncellenir.
CafeBrand activeCafeBrand = cafeBrands[0];

/// Admin panelinden eklenen kategoriler için seçilebilir ikonlar.
const categoryIconOptions = <(String key, String label, IconData icon)>[
  ('coffee', 'Kahve', Icons.local_cafe_rounded),
  ('iced', 'Soğuk', Icons.ac_unit_rounded),
  ('bakery', 'Fırın', Icons.bakery_dining_rounded),
  ('cake', 'Tatlı', Icons.cake_rounded),
  ('food', 'Yemek', Icons.restaurant_rounded),
  ('drink', 'İçecek', Icons.local_bar_rounded),
  ('icecream', 'Dondurma', Icons.icecream_rounded),
  ('star', 'Özel', Icons.auto_awesome_rounded),
];

IconData categoryIconForKey(String key) => categoryIconOptions
    .where((e) => e.$1 == key)
    .map((e) => e.$3)
    .firstOrNull ??
    Icons.local_cafe_rounded;

/// Menü kategorisi.
class Category {
  const Category({
    required this.id,
    required String name,
    required this.tagline,
    required this.icon,
    this.customizable = false,
    this.custom = false,
    this.iconKey = 'coffee',
  }) : defaultName = name;

  final String id;

  /// Menüdeki özgün ad.
  final String defaultName;

  /// Görünen ad: admin değiştirdiyse onun verdiği ad.
  String get name => categoryNameOverrides[id] ?? defaultName;

  bool get renamed => categoryNameOverrides.containsKey(id);
  final String tagline;
  final IconData icon;

  /// Süt, shot, şurup gibi ekstraların seçilebildiği kategori.
  final bool customizable;

  /// Admin panelinden sonradan eklendiyse true.
  final bool custom;

  /// İkon anahtarı (sunucu kaydı için).
  final String iconKey;

  Map<String, Object?> toJson() => {
    'name': defaultName,
    'tagline': tagline,
    'iconKey': iconKey,
    'customizable': customizable,
  };

  static Category? fromJson(Map<String, Object?> data, {required String id}) {
    final name = data['name'];
    if (name is! String || validateCategoryName(name) != null) return null;
    final tagline = data['tagline'] is String
        ? (data['tagline'] as String).trim()
        : '';
    final iconKey = data['iconKey'] is String
        ? data['iconKey'] as String
        : 'coffee';
    final customizable = data['customizable'] == true;
    return Category(
      id: id,
      name: name.trim(),
      tagline: tagline.isEmpty ? 'Özel menü seçkisi' : tagline,
      icon: categoryIconForKey(iconKey),
      customizable: customizable,
      custom: true,
      iconKey: iconKey,
    );
  }
}

/// Ürün boyut seçeneği (ör. "Küçük boy 185 ₺", "Orta boy 215 ₺", "2 Kişilik 380 ₺").
class SizeOption {
  const SizeOption(this.name, this.price);

  final String name;
  final int price;
}

const maxSizesPerProduct = 8;

const defaultSmallSizeDiscount = 15;

/// Kayıttaki boyut listesini doğrulayarak okur.
List<SizeOption> parseSizes(Object? raw) {
  final out = <SizeOption>[];
  if (raw is! List) return out;
  for (final s in raw.take(maxSizesPerProduct)) {
    if (s is! Map) continue;
    final n = s['name'];
    final p = s['price'];
    if (n is String &&
        n.trim().isNotEmpty &&
        n.trim().length <= 32 &&
        p is int &&
        p >= 1 &&
        p <= maxPrice) {
      out.add(SizeOption(n.trim(), p));
    }
  }
  return out;
}

/// Menüdeki tek bir ürün. Fiyatlar tam TL cinsindendir.
class Product {
  const Product(
    this.categoryId,
    this.name,
    this.price, {
    this.largePrice,
    this.popular = false,
    this.extras = const [],
    this.sizes = const [],
    this.custom = false,
    this.remoteId,
    this.replacesDrinkExtras = false,
    this.edited = false,
    this.baseName,
  });

  final String categoryId;

  /// Görünen ad (admin değiştirdiyse onun verdiği ad).
  final String name;

  /// Admin adı değiştirdiyse özgün ad. Ürün kimliği hep özgün addan
  /// oluşur; böylece sepet, düzenleme ve resim kayıtları bozulmaz.
  final String? baseName;

  /// Menüdeki özgün ad.
  String get defaultName => baseName ?? name;

  /// Adı admin tarafından değiştirildi mi?
  bool get renamed => baseName != null && baseName != name;
  final int price;

  /// Varsa "Büyük" boy fiyatı (soğuk kahveler). Yoksa büyük boy +20 ₺ ekstra.
  final int? largePrice;
  final bool popular;

  /// Bu ürüne özel ekstralar (admin panelinden eklenen ürünlerde).
  final List<Extra> extras;

  /// Admin tarafından tanımlanan özel boyutlar (boşsa varsayılan boyutlar üretilir).
  final List<SizeOption> sizes;

  /// Ürünün müşteriye ve admin kupon ekranına sunulan aktif boyut listesi.
  List<SizeOption> get availableSizes {
    if (sizes.isNotEmpty) return sizes;
    if (category.customizable) {
      final smallPrice = price > defaultSmallSizeDiscount + 10
          ? price - defaultSmallSizeDiscount
          : price;
      return [
        SizeOption('Küçük boy', smallPrice),
        SizeOption('Orta boy', price),
        SizeOption('Büyük boy', largePrice ?? price + largeSizeSurcharge),
      ];
    }
    return [SizeOption('Standart', price)];
  }

  /// Admin panelinden eklendiyse true; yalnızca bunlar silinebilir.
  final bool custom;

  /// Sunucudaki belge kimliği (yalnızca admin'in eklediği ürünlerde).
  final String? remoteId;

  /// true ise kategorinin ortak ekstraları (shot, şurup…) yerine yalnızca
  /// [extras] gösterilir. Admin ürünü düzenleyince true olur.
  final bool replacesDrinkExtras;

  /// Admin fiyat/ekstraları değiştirdiyse true.
  final bool edited;

  String get id => '$categoryId/$defaultName';
  Category get category => categoryById(categoryId);

  /// Müşterinin seçebileceği ekstralar (süt seçenekleri hariç).
  List<Extra> get options => [
    if (category.customizable && !replacesDrinkExtras) ...drinkExtras,
    ...extras,
  ];

  /// Admin düzenlemesini uygular.
  Product withEdit(ProductEdit e) => Product(
    categoryId,
    e.name ?? defaultName,
    e.sizes.isNotEmpty ? e.sizes.first.price : e.price,
    largePrice: largePrice == null ? null : (e.largePrice ?? largePrice),
    popular: popular,
    extras: e.extras,
    sizes: e.sizes.isNotEmpty ? e.sizes : sizes,
    custom: custom,
    remoteId: remoteId,
    replacesDrinkExtras: true,
    edited: true,
    baseName: defaultName,
  );

  Map<String, Object?> toJson() => {
    'categoryId': categoryId,
    'name': name,
    'price': price,
    'extras': [
      for (final e in extras) {'name': e.name, 'price': e.price},
    ],
    if (sizes.isNotEmpty)
      'sizes': [
        for (final s in sizes) {'name': s.name, 'price': s.price},
      ],
  };

  /// Kayıttan okunan ürünü doğrular; bozuk ya da geçersiz kayıtta null döner.
  static Product? fromJson(Object? json, {String? remoteId}) {
    if (json is! Map) return null;
    final cat = json['categoryId'];
    final name = json['name'];
    final price = json['price'];
    final rawExtras = json['extras'];
    if (cat is! String || !categories.any((c) => c.id == cat)) return null;
    if (name is! String || validateProductName(name) != null) return null;
    if (price is! int || price < 1 || price > maxPrice) return null;
    final extras = parseExtras(rawExtras);
    final sizes = parseSizes(json['sizes']);
    return Product(
      cat,
      name.trim(),
      sizes.isNotEmpty ? sizes.first.price : price,
      extras: extras,
      sizes: sizes,
      custom: true,
      remoteId: remoteId,
    );
  }
}

/// Admin'in bir ürün için kaydettiği fiyat, boyutlar ve ekstralar.
class ProductEdit {
  const ProductEdit({
    required this.price,
    this.largePrice,
    this.extras = const [],
    this.sizes = const [],
    this.name,
  });

  /// Yeni ad; null ise özgün ad kullanılır.
  final String? name;
  final int price;
  final int? largePrice;
  final List<Extra> extras;
  final List<SizeOption> sizes;

  Map<String, Object?> toJson(String productId) => {
    'productId': productId,
    'name': ?name,
    'price': price,
    'largePrice': ?largePrice,
    'extras': [
      for (final e in extras) {'name': e.name, 'price': e.price},
    ],
    if (sizes.isNotEmpty)
      'sizes': [
        for (final s in sizes) {'name': s.name, 'price': s.price},
      ],
  };

  /// Kayıttan okur ve doğrular; geçersizse null.
  static (String, ProductEdit)? fromJson(Object? json) {
    if (json is! Map) return null;
    final id = json['productId'];
    final price = json['price'];
    final large = json['largePrice'];
    final name = json['name'];
    if (name != null &&
        (name is! String || validateProductName(name) != null)) {
      return null;
    }
    if (id is! String || id.isEmpty || id.length > 140) return null;
    if (price is! int || price < 1 || price > maxPrice) return null;
    if (large != null && (large is! int || large < 1 || large > maxPrice)) {
      return null;
    }
    return (
      id,
      ProductEdit(
        price: price,
        largePrice: large as int?,
        extras: parseExtras(json['extras']),
        sizes: parseSizes(json['sizes']),
        name: (name as String?)?.trim(),
      ),
    );
  }
}

/// Kayıttaki ekstra listesini doğrulayarak okur; geçersiz satırları atlar.
List<Extra> parseExtras(Object? raw) {
  final extras = <Extra>[];
  if (raw is! List) return extras;
  for (final (i, e) in raw.take(maxExtrasPerProduct).indexed) {
    if (e is! Map) continue;
    final n = e['name'];
    final p = e['price'];
    if (n is String &&
        validateExtraName(n) == null &&
        p is int &&
        p >= 0 &&
        p <= maxPrice) {
      extras.add(Extra('x$i', n.trim(), p));
    }
  }
  return extras;
}

/// Admin'in değiştirdiği kategori adları (kategori kimliği → ad).
/// [AppState] sunucudan gelen değerlerle günceller.
final Map<String, String> categoryNameOverrides = {};

String? validateCategoryName(String? v) {
  final t = v?.trim() ?? '';
  if (t.length < 2) return 'Kategori adını girin';
  if (t.length > 40) return 'En fazla 40 karakter';
  if (RegExp(r'[\u0000-\u001F\u007F<>]').hasMatch(t)) {
    return 'Geçersiz karakter içeriyor';
  }
  return null;
}

const maxPrice = 100000;
const maxNameLength = 60;
const maxExtrasPerProduct = 10;

String? validateProductName(String? v) {
  final t = v?.trim() ?? '';
  if (t.isEmpty) return 'Ürün adını girin';
  if (t.length > maxNameLength) return 'En fazla $maxNameLength karakter';
  if (RegExp(r'[\u0000-\u001F\u007F<>]').hasMatch(t)) {
    return 'Geçersiz karakter içeriyor';
  }
  return null;
}

String? validateExtraName(String? v) {
  final t = v?.trim() ?? '';
  if (t.isEmpty) return 'Ekstra adını girin';
  if (t.length > 40) return 'En fazla 40 karakter';
  if (RegExp(r'[\u0000-\u001F\u007F<>]').hasMatch(t)) {
    return 'Geçersiz karakter içeriyor';
  }
  return null;
}

/// Fiyat doğrulaması. [allowZero] ekstralar için (ücretsiz ekstra olabilir).
String? validatePrice(String? v, {bool allowZero = false}) {
  final t = v?.trim() ?? '';
  if (t.isEmpty) return 'Fiyat girin';
  final n = int.tryParse(t);
  if (n == null) return 'Tam sayı girin (₺)';
  if (n < (allowZero ? 0 : 1)) {
    return allowZero ? '0 veya üzeri' : '0\'dan büyük olmalı';
  }
  if (n > maxPrice) return 'En fazla ${formatPrice(maxPrice)}';
  return null;
}

/// Ürün seçeneği (ekstra).
class Extra {
  const Extra(this.id, this.name, this.price);
  final String id;
  final String name;
  final int price;
}

const largeSizeSurcharge = 20;

const milkOptions = <Extra>[
  Extra('milk-normal', 'Normal süt', 0),
  Extra('milk-oat', 'Yulaf sütü', 30),
  Extra('milk-almond', 'Badem sütü', 30),
];

const drinkExtras = <Extra>[
  Extra('shot', 'Extra shot', 30),
  Extra('syrup', 'Extra şurup', 25),
  Extra('whip', 'Extra şanti', 20),
  Extra('belgian', 'Belçika çikolatası', 40),
];

/// Admin'in eklediği özel kategoriler ([AppState] tarafından güncellenir).
final List<Category> customCategories = [];

/// Admin'in sildiği/gizlediği kategori kimlikleri ([AppState] tarafından güncellenir).
final Set<String> hiddenCategoryIds = {};

/// Aktif markanın görünür kategorileri (varsayılanlar + admin'in ekledikleri).
List<Category> get categories {
  final list = [
    for (final c in activeCafeBrand.categories)
      if (!hiddenCategoryIds.contains(c.id)) c,
    for (final c in customCategories)
      if (!hiddenCategoryIds.contains(c.id)) c,
  ];
  return list.isEmpty ? activeCafeBrand.categories : list;
}

Category categoryById(String id) =>
    categories.firstWhere((c) => c.id == id, orElse: () => categories.first);

/// Aktif markanın varsayılan ürünleri.
List<Product> get products => activeCafeBrand.products;

List<Product> productsIn(String categoryId, [Iterable<Product>? from]) =>
    (from ?? products).where((p) => p.categoryId == categoryId).toList();

/// Türkçe büyük/küçük harf duyarsız arama.
String _fold(String s) => s
    .replaceAll('İ', 'i')
    .replaceAll('I', 'ı')
    .toLowerCase()
    .replaceAll('ı', 'i')
    .replaceAll('ş', 's')
    .replaceAll('ğ', 'g')
    .replaceAll('ü', 'u')
    .replaceAll('ö', 'o')
    .replaceAll('ç', 'c');

List<Product> searchProducts(String query, [Iterable<Product>? from]) {
  final q = _fold(query.trim());
  if (q.isEmpty) return const [];
  return (from ?? products)
      .where(
        (p) => _fold(p.name).contains(q) || _fold(p.category.name).contains(q),
      )
      .toList();
}

String formatPrice(int tl) {
  final s = tl.toString();
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
    buf.write(s[i]);
  }
  return '$buf ₺';
}
