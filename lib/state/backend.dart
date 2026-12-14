import 'dart:async';
import 'dart:typed_data';

import '../data/campaign.dart';
import '../data/menu.dart';

/// Giriş yapmış kullanıcı.
class BackendUser {
  const BackendUser({
    required this.uid,
    required this.phone,
    required this.isAdmin,
    this.name = '',
  });

  final String uid;
  final String phone;
  final String name;
  final bool isAdmin;
}

/// Kullanıcıya gösterilebilecek hata.
class BackendError implements Exception {
  const BackendError(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Uygulama veri katmanı arayüzü.
abstract class Backend {
  Stream<BackendUser?> userChanges();
  Stream<List<Product>> customProducts();

  /// Doğrudan giriş yapar.
  Future<void> signIn(String phone, {bool admin = false, String name = ''});
  Future<void> signOut();
  Future<void> addProduct(Product product);
  Future<void> deleteProduct(Product product);

  /// Kategori kimliği → admin'in verdiği ad.
  Stream<Map<String, String>> categoryNames();

  /// [name] null ise özgün ada döner.
  Future<void> renameCategory(String categoryId, String? name);

  /// Ürün kimliği ([Product.id]) → admin düzenlemesi.
  Stream<Map<String, ProductEdit>> productEdits();

  /// [edit] null ise ürün özgün fiyat ve ekstralarına döner.
  Future<void> editProduct(String productId, ProductEdit? edit);

  /// Resmi olan ürün/kategori/kampanya anahtarları → sürüm.
  Stream<Map<String, int>> imageIndex();
  Future<Uint8List?> loadImage(String key);

  /// [bytes] null ise resim kaldırılır.
  Future<void> setImage(String key, Uint8List? bytes);

  /// Kayıtlı kampanyalar.
  Stream<List<Campaign>> campaigns();
  Future<void> saveCampaign(Campaign campaign);
  Future<void> deleteCampaign(String campaignId);

  /// Uygulama içi gönderilen bildirimler.
  Stream<List<AppNotification>> notifications();
  Future<void> sendNotification(AppNotification notification);

  /// Admin panelinde kayıtlı telefon bildirimi şablonları.
  Stream<List<SavedNotification>> savedNotifications();
  Future<void> saveNotificationTemplate(SavedNotification template);
  Future<void> deleteNotificationTemplate(String id);

  /// Admin'in eklediği özel kategoriler ve sildiği/gizlediği kategori kimlikleri.
  Stream<List<Category>> customCategories();
  Stream<Set<String>> hiddenCategories();
  Future<void> addCategory(Category category);
  Future<void> deleteCategory(String categoryId);

  /// Kahve çekirdeği kuponuyla alınabilen ürün kuralları:
  /// ürün kimliği → izin verilen boy adları (null = varsayılan kahveler).
  Stream<Map<String, Set<String>>?> rewardRules();
  Future<void> setRewardRules(Map<String, Set<String>> rules);
}

/// Bellek içi yerel veri katmanı.
class FakeBackend implements Backend {
  FakeBackend({Set<String>? admins}) : admins = admins ?? {};

  final Set<String> admins;
  final _uids = <String, String>{};
  final _userCtrl = StreamController<BackendUser?>.broadcast();
  final _productCtrl = StreamController<List<Product>>.broadcast();
  final List<Product> _products = [];
  final _names = <String, String>{};
  final _namesCtrl = StreamController<Map<String, String>>.broadcast();
  final _edits = <String, ProductEdit>{};
  final _editsCtrl = StreamController<Map<String, ProductEdit>>.broadcast();
  BackendUser? _current;
  var _id = 0;

  /// Dinlemeye başlandığı anda mevcut değeri, sonra değişiklikleri verir.
  static Stream<T> _withCurrent<T>(T Function() current, Stream<T> changes) {
    late final StreamController<T> c;
    StreamSubscription<T>? sub;
    c = StreamController<T>(
      onListen: () {
        c.add(current());
        sub = changes.listen(c.add);
      },
      onCancel: () => sub?.cancel(),
    );
    return c.stream;
  }

  @override
  Stream<BackendUser?> userChanges() =>
      _withCurrent(() => _current, _userCtrl.stream);

  @override
  Stream<List<Product>> customProducts() =>
      _withCurrent(() => List.of(_products), _productCtrl.stream);

  void _emitUser(BackendUser? u) {
    _current = u;
    _userCtrl.add(u);
  }

  @override
  Future<void> signIn(String phone, {bool admin = false, String name = ''}) async {
    final key = phone.isNotEmpty ? phone : (admin ? 'admin' : 'customer');
    final uid = _uids.putIfAbsent(key, () => 'u${_id++}');
    _emitUser(
      BackendUser(
        uid: uid,
        phone: phone,
        name: name,
        isAdmin: admin || admins.contains(phone),
      ),
    );
  }

  @override
  Future<void> signOut() async => _emitUser(null);

  @override
  Future<void> addProduct(Product product) async {
    _requireAdmin();
    _products.add(Product.fromJson(product.toJson(), remoteId: 'p${_id++}')!);
    _productCtrl.add(List.of(_products));
  }

  @override
  Future<void> deleteProduct(Product product) async {
    _requireAdmin();
    _products.removeWhere((p) => p.remoteId == product.remoteId);
    _productCtrl.add(List.of(_products));
  }

  void _requireAdmin() {
    if (!(_current?.isAdmin ?? false)) {
      throw const BackendError('Bu işlem için yetkiniz yok');
    }
  }

  @override
  Stream<Map<String, String>> categoryNames() =>
      _withCurrent(() => Map.of(_names), _namesCtrl.stream);

  @override
  Future<void> renameCategory(String categoryId, String? name) async {
    _requireAdmin();
    name == null ? _names.remove(categoryId) : _names[categoryId] = name;
    _namesCtrl.add(Map.of(_names));
  }

  @override
  Stream<Map<String, ProductEdit>> productEdits() =>
      _withCurrent(() => Map.of(_edits), _editsCtrl.stream);

  @override
  Future<void> editProduct(String productId, ProductEdit? edit) async {
    _requireAdmin();
    edit == null ? _edits.remove(productId) : _edits[productId] = edit;
    _editsCtrl.add(Map.of(_edits));
  }

  final images = <String, Uint8List>{};
  final _imageVersions = <String, int>{};
  final _imagesCtrl = StreamController<Map<String, int>>.broadcast();

  @override
  Stream<Map<String, int>> imageIndex() =>
      _withCurrent(() => Map.of(_imageVersions), _imagesCtrl.stream);

  @override
  Future<Uint8List?> loadImage(String key) async => images[key];

  @override
  Future<void> setImage(String key, Uint8List? bytes) async {
    _requireAdmin();
    if (bytes == null) {
      images.remove(key);
      _imageVersions.remove(key);
    } else {
      images[key] = bytes;
      _imageVersions[key] = _id++;
    }
    _imagesCtrl.add(Map.of(_imageVersions));
  }

  final List<Campaign> _campaigns = List.of(starterCampaigns);
  final _campaignsCtrl = StreamController<List<Campaign>>.broadcast();
  final List<AppNotification> _notifications = [];
  final _notificationsCtrl = StreamController<List<AppNotification>>.broadcast();

  @override
  Stream<List<Campaign>> campaigns() =>
      _withCurrent(() => List.of(_campaigns), _campaignsCtrl.stream);

  @override
  Future<void> saveCampaign(Campaign campaign) async {
    _requireAdmin();
    final idx = _campaigns.indexWhere((c) => c.id == campaign.id);
    if (idx >= 0) {
      _campaigns[idx] = campaign;
    } else {
      _campaigns.insert(0, campaign);
    }
    _campaignsCtrl.add(List.of(_campaigns));
  }

  @override
  Future<void> deleteCampaign(String campaignId) async {
    _requireAdmin();
    _campaigns.removeWhere((c) => c.id == campaignId);
    final imgKey = campaignImageKey(campaignId);
    images.remove(imgKey);
    _imageVersions.remove(imgKey);
    _imagesCtrl.add(Map.of(_imageVersions));
    _campaignsCtrl.add(List.of(_campaigns));
  }

  @override
  Stream<List<AppNotification>> notifications() =>
      _withCurrent(() => List.of(_notifications), _notificationsCtrl.stream);

  @override
  Future<void> sendNotification(AppNotification notification) async {
    _requireAdmin();
    _notifications.insert(0, notification);
    _notificationsCtrl.add(List.of(_notifications));
  }

  final List<SavedNotification> _savedNotifications = List.of(
    starterSavedNotifications,
  );
  final _savedNotificationsCtrl =
      StreamController<List<SavedNotification>>.broadcast();

  @override
  Stream<List<SavedNotification>> savedNotifications() => _withCurrent(
    () => List.of(_savedNotifications),
    _savedNotificationsCtrl.stream,
  );

  @override
  Future<void> saveNotificationTemplate(SavedNotification template) async {
    _requireAdmin();
    final idx = _savedNotifications.indexWhere((n) => n.id == template.id);
    if (idx >= 0) {
      _savedNotifications[idx] = template;
    } else {
      _savedNotifications.insert(0, template);
    }
    _savedNotificationsCtrl.add(List.of(_savedNotifications));
  }

  @override
  Future<void> deleteNotificationTemplate(String id) async {
    _requireAdmin();
    _savedNotifications.removeWhere((n) => n.id == id);
    _savedNotificationsCtrl.add(List.of(_savedNotifications));
  }

  final List<Category> _customCategories = [];
  final _customCategoriesCtrl = StreamController<List<Category>>.broadcast();
  final Set<String> _hiddenCategories = {};
  final _hiddenCategoriesCtrl = StreamController<Set<String>>.broadcast();

  @override
  Stream<List<Category>> customCategories() => _withCurrent(
    () => List.of(_customCategories),
    _customCategoriesCtrl.stream,
  );

  @override
  Stream<Set<String>> hiddenCategories() => _withCurrent(
    () => Set.of(_hiddenCategories),
    _hiddenCategoriesCtrl.stream,
  );

  @override
  Future<void> addCategory(Category category) async {
    _requireAdmin();
    _hiddenCategories.remove(category.id);
    _customCategories.removeWhere((c) => c.id == category.id);
    _customCategories.add(category);
    _hiddenCategoriesCtrl.add(Set.of(_hiddenCategories));
    _customCategoriesCtrl.add(List.of(_customCategories));
  }

  @override
  Future<void> deleteCategory(String categoryId) async {
    _requireAdmin();
    final isDefault = activeCafeBrand.categories.any((c) => c.id == categoryId);
    if (isDefault) {
      _hiddenCategories.add(categoryId);
      _hiddenCategoriesCtrl.add(Set.of(_hiddenCategories));
    } else {
      _customCategories.removeWhere((c) => c.id == categoryId);
      _customCategoriesCtrl.add(List.of(_customCategories));
    }
  }

  Map<String, Set<String>>? _rewardRules;
  final _rewardRulesCtrl =
      StreamController<Map<String, Set<String>>?>.broadcast();

  static Map<String, Set<String>>? _cloneRules(
    Map<String, Set<String>>? src,
  ) => src == null
      ? null
      : {for (final e in src.entries) e.key: Set.of(e.value)};

  @override
  Stream<Map<String, Set<String>>?> rewardRules() =>
      _withCurrent(() => _cloneRules(_rewardRules), _rewardRulesCtrl.stream);

  @override
  Future<void> setRewardRules(Map<String, Set<String>> rules) async {
    _requireAdmin();
    _rewardRules = _cloneRules(rules);
    _rewardRulesCtrl.add(_cloneRules(_rewardRules));
  }
}

/// Ürün/kategori/kampanya resim anahtarı: `c_<kategori>`, `p_<ürün>`, `k_<kampanya>`.
bool validImageKey(String key) =>
    key.length <= 300 && RegExp(r'^[cpk]_[A-Za-z0-9%._~-]+$').hasMatch(key);

/// En fazla bu kadar bayt.
const maxImageBytes = 900 * 1024;

/// Yalnızca JPEG, PNG ve WebP kabul edilir.
String? validateImageBytes(Uint8List b) {
  if (b.isEmpty) return 'Resim okunamadı';
  if (b.length > maxImageBytes) {
    return 'Resim çok büyük (en fazla ${maxImageBytes ~/ 1024} KB)';
  }
  bool starts(List<int> sig) =>
      b.length >= sig.length &&
      [for (var i = 0; i < sig.length; i++) b[i] == sig[i]].every((x) => x);
  final jpeg = starts([0xFF, 0xD8, 0xFF]);
  final png = starts([0x89, 0x50, 0x4E, 0x47]);
  final webp =
      starts([0x52, 0x49, 0x46, 0x46]) &&
      b.length > 12 &&
      String.fromCharCodes(b.sublist(8, 12)) == 'WEBP';
  return jpeg || png || webp ? null : 'Yalnızca JPEG, PNG veya WebP resim';
}
