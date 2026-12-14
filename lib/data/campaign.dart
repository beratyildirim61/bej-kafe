/// Ana ekranda kahve çekirdeklerinin üzerinde kayan kampanya kartı.
class Campaign {
  const Campaign({
    required this.id,
    required this.title,
    required this.subtitle,
    this.badge = 'KAMPANYA',
    this.colorIndex = 0,
    required this.createdAt,
    this.lastNotifiedAt,
    this.notifyCount = 0,
  });

  final String id;
  final String title;
  final String subtitle;
  final String badge;
  final int colorIndex;
  final DateTime createdAt;
  final DateTime? lastNotifiedAt;
  final int notifyCount;

  Campaign copyWith({
    String? id,
    String? title,
    String? subtitle,
    String? badge,
    int? colorIndex,
    DateTime? createdAt,
    DateTime? lastNotifiedAt,
    int? notifyCount,
  }) => Campaign(
    id: id ?? this.id,
    title: title ?? this.title,
    subtitle: subtitle ?? this.subtitle,
    badge: badge ?? this.badge,
    colorIndex: colorIndex ?? this.colorIndex,
    createdAt: createdAt ?? this.createdAt,
    lastNotifiedAt: lastNotifiedAt ?? this.lastNotifiedAt,
    notifyCount: notifyCount ?? this.notifyCount,
  );

  Map<String, Object?> toJson() => {
    'title': title,
    'subtitle': subtitle,
    'badge': badge,
    'colorIndex': colorIndex,
    'createdAtMs': createdAt.millisecondsSinceEpoch,
    if (lastNotifiedAt != null)
      'lastNotifiedAtMs': lastNotifiedAt!.millisecondsSinceEpoch,
    'notifyCount': notifyCount,
  };

  static Campaign? fromJson(Map<String, Object?> data, {required String id}) {
    final title = data['title'] is String ? (data['title'] as String).trim() : '';
    final subtitle = data['subtitle'] is String ? (data['subtitle'] as String).trim() : '';
    final badge = data['badge'] is String ? (data['badge'] as String).trim() : '';
    final colorIndex = data['colorIndex'] is int ? data['colorIndex'] as int : 0;
    final createdMs = data['createdAtMs'] is int
        ? data['createdAtMs'] as int
        : DateTime.now().millisecondsSinceEpoch;
    final lastNotifiedMs = data['lastNotifiedAtMs'] is int
        ? data['lastNotifiedAtMs'] as int
        : null;
    final notifyCount = data['notifyCount'] is int ? data['notifyCount'] as int : 0;
    return Campaign(
      id: id,
      title: title,
      subtitle: subtitle,
      badge: badge,
      colorIndex: colorIndex,
      createdAt: DateTime.fromMillisecondsSinceEpoch(createdMs),
      lastNotifiedAt: lastNotifiedMs == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(lastNotifiedMs),
      notifyCount: notifyCount,
    );
  }
}

/// Uygulamadaki kullanıcılara gönderilen kampanya bildirimi.
class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.sentAt,
    this.campaignId,
  });

  final String id;
  final String title;
  final String body;
  final DateTime sentAt;
  final String? campaignId;

  Map<String, Object?> toJson() => {
    'title': title,
    'body': body,
    'sentAtMs': sentAt.millisecondsSinceEpoch,
    if (campaignId != null) 'campaignId': campaignId,
  };

  static AppNotification? fromJson(
    Map<String, Object?> data, {
    required String id,
  }) {
    final title = data['title'];
    final body = data['body'];
    if (title is! String || title.trim().isEmpty) return null;
    if (body is! String) return null;
    final sentMs = data['sentAtMs'] is int
        ? data['sentAtMs'] as int
        : DateTime.now().millisecondsSinceEpoch;
    return AppNotification(
      id: id,
      title: title.trim(),
      body: body.trim(),
      sentAt: DateTime.fromMillisecondsSinceEpoch(sentMs),
      campaignId: data['campaignId'] is String
          ? data['campaignId'] as String
          : null,
    );
  }
}

/// Başlangıç kampanyaları (admin yenilerini ekleyip bunları düzenleyip silebilir).
final List<Campaign> starterCampaigns = [
  Campaign(
    id: 'starter_morning',
    title: 'Sabah Kahvesinde %20 İndirim',
    subtitle: 'Hafta içi 11:00\'e kadar tüm filtre ve espresso içeceklerde geçerli.',
    badge: 'SABAH FIRSATI',
    colorIndex: 0,
    createdAt: DateTime(2026, 1, 1, 9, 0),
  ),
  Campaign(
    id: 'starter_croissant',
    title: 'Taze Kruvasan + Kahve',
    subtitle: 'Fırından yeni çıkan tereyağlı kruvasan ile dilediğin kahve özel fiyata.',
    badge: 'GÜNÜN MENÜSÜ',
    colorIndex: 1,
    createdAt: DateTime(2026, 1, 1, 10, 0),
  ),
  Campaign(
    id: 'starter_dessert',
    title: 'San Sebastian & Latte Keyfi',
    subtitle: 'Akşamüstü tatlı molasında seçili tatlıların yanında kahve ayrıcalığı.',
    badge: 'TATLI SAATİ',
    colorIndex: 2,
    createdAt: DateTime(2026, 1, 1, 11, 0),
  ),
];

/// Kampanya resmi anahtarı (`k_<id>`).
String campaignImageKey(String campaignId) =>
    'k_${Uri.encodeComponent(campaignId)}';

/// Admin panelinde kaydedilen ve istenildiğinde telefonlara gönderilebilen
/// bildirim şablonu (kampanya görsellerinden tamamen ayrıdır).
class SavedNotification {
  const SavedNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.createdAt,
    this.lastSentAt,
    this.sentCount = 0,
  });

  final String id;
  final String title;
  final String body;
  final DateTime createdAt;
  final DateTime? lastSentAt;
  final int sentCount;

  SavedNotification copyWith({
    String? title,
    String? body,
    DateTime? lastSentAt,
    int? sentCount,
  }) => SavedNotification(
    id: id,
    title: title ?? this.title,
    body: body ?? this.body,
    createdAt: createdAt,
    lastSentAt: lastSentAt ?? this.lastSentAt,
    sentCount: sentCount ?? this.sentCount,
  );

  Map<String, Object?> toJson() => {
    'title': title,
    'body': body,
    'createdAtMs': createdAt.millisecondsSinceEpoch,
    if (lastSentAt != null) 'lastSentAtMs': lastSentAt!.millisecondsSinceEpoch,
    'sentCount': sentCount,
  };

  static SavedNotification? fromJson(
    Map<String, Object?> data, {
    required String id,
  }) {
    final title = data['title'];
    final body = data['body'];
    if (title is! String || title.trim().isEmpty) return null;
    if (body is! String || body.trim().isEmpty) return null;
    final createdMs = data['createdAtMs'] is int
        ? data['createdAtMs'] as int
        : DateTime.now().millisecondsSinceEpoch;
    final lastSentMs = data['lastSentAtMs'] is int
        ? data['lastSentAtMs'] as int
        : null;
    final sentCount = data['sentCount'] is int ? data['sentCount'] as int : 0;
    return SavedNotification(
      id: id,
      title: title.trim(),
      body: body.trim(),
      createdAt: DateTime.fromMillisecondsSinceEpoch(createdMs),
      lastSentAt: lastSentMs == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(lastSentMs),
      sentCount: sentCount,
    );
  }
}

final List<SavedNotification> starterSavedNotifications = [
  SavedNotification(
    id: 'notif_tpl_2for1',
    title: 'Bugün 2 Kahve Alana 1\'i Bedava!',
    body: 'Bugüne özel tüm kahvelerde 2 al 1 öde fırsatı seni bekliyor.',
    createdAt: DateTime(2026, 1, 1, 9, 0),
  ),
  SavedNotification(
    id: 'notif_tpl_fresh',
    title: 'Fırından Yeni Çıktı!',
    body: 'Sıcacık tereyağlı kruvasanlar ve taze tatlılar tezgahta.',
    createdAt: DateTime(2026, 1, 1, 10, 0),
  ),
];
