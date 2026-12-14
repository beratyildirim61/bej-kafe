# Bej Kafe (Rize)

Bej Patisserie & Bakery (Rize) için Flutter menü ve sipariş uygulaması (iOS, Android, Web, macOS).

## Çalıştırma

```bash
flutter pub get
flutter run            # bağlı cihaz / simülatör
flutter run -d chrome  # web
flutter test
```

## Yapı

- `lib/data/menu.dart` ve `lib/data/cafe_themes.dart`: Bej menü kategorileri, ürünleri ve işletme bilgileri.
- `lib/data/campaign.dart`: Ana ekran kampanya afişleri ve kayıtlı bildirim şablonları.
- `lib/state/app_state.dart`: sepet, favoriler, siparişler, çekirdek kuponları, kampanyalar ve admin işlemleri.
- `lib/state/image_compressor.dart`: yüklenen tüm görseller için otomatik sıkıştırma (Web Canvas + WebP / mobil & masaüstü isolate JPEG).
- `lib/screens/`: ana sayfa, menü, ürün detayı, sepet, ödeme, siparişler, profil ve admin paneli.
- `lib/widgets/`: ortak kartlar, kampanya vitrini, çekirdek kartı ve marka bileşenleri.
- `lib/theme.dart`: Bej renk paleti, açık-koyu tema ve responsive ekran genişliği eşikleri.

Telefonda alt gezinme çubuğu, 600px üstünde yan ray, 1100px üstünde logolu geniş yan menü kullanılır.
