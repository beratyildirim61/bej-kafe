import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:bej_kafe/data/menu.dart';
import 'package:bej_kafe/main.dart';
import 'package:bej_kafe/state/app_state.dart';
import 'package:bej_kafe/state/image_compressor.dart';

void main() {
  testWidgets('Bej uygulaması açılır ve menüsü yüklenir', (tester) async {
    final state = AppState();
    addTearDown(state.dispose);

    expect(state.currentBrand.id, 'bej');
    expect(categories.length, greaterThanOrEqualTo(4));
    expect(products.length, greaterThanOrEqualTo(10));

    await tester.pumpWidget(KafeApp(state: state));
    await tester.pumpAndSettle();

    expect(find.byType(MaterialApp), findsOneWidget);
    expect(find.textContaining('Bej'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  test('SMS doğrulaması olmadan müşteri ve admin girişi çalışır', () async {
    final state = AppState();
    addTearDown(state.dispose);

    expect(await state.signIn('0532 123 45 67'), isNull);
    await Future<void>.delayed(Duration.zero);
    expect(state.user?.phone, '+905321234567');
    expect(state.isAdmin, isFalse);

    await state.logout();
    await Future<void>.delayed(Duration.zero);
    expect(state.user, isNull);

    expect(await state.signIn('0532 123 45 67', admin: true), isNull);
    await Future<void>.delayed(Duration.zero);
    expect(state.isAdmin, isTrue);
  });

  test('Büyük görsel otomatik olarak hedef boyutun altına sıkıştırılır', () async {
    final rng = math.Random(42);
    final large = img.Image(width: 1600, height: 1200);
    for (var y = 0; y < large.height; y++) {
      for (var x = 0; x < large.width; x++) {
        large.setPixelRgb(
          x,
          y,
          rng.nextInt(256),
          rng.nextInt(256),
          rng.nextInt(256),
        );
      }
    }
    final raw = Uint8List.fromList(img.encodeJpg(large, quality: 100));
    expect(raw.length, greaterThan(1024 * 1024));

    final compressed = await compressMenuImage(raw);
    expect(validateImageBytes(compressed), isNull);
    expect(compressed.length, lessThanOrEqualTo(180 * 1024));
    expect(compressed.length, lessThan(raw.length));
  });

  test('Admin kampanya kaydedebilir ve uygulamadakilere bildirim gönderebilir', () async {
    final state = AppState();
    addTearDown(state.dispose);

    expect(await state.signIn('0532 123 45 67', admin: true), isNull);
    await Future<void>.delayed(Duration.zero);

    final initialCount = state.campaigns.length;
    expect(
      await state.saveCampaign(
        title: 'Hafta Sonu %25',
        subtitle: 'Tüm kahvelerde geçerli',
        badge: '%25',
        sendNotification: true,
      ),
      isNull,
    );
    await Future<void>.delayed(Duration.zero);

    expect(state.campaigns.length, initialCount + 1);
    expect(state.campaigns.first.title, 'Hafta Sonu %25');
    expect(state.campaigns.first.notifyCount, 1);
    expect(state.notifications.length, 1);
    expect(state.unreadNotificationCount, 1);

    // Kayıtlı kampanyaya tekrar bildirim gönderme
    expect(
      await state.sendCampaignNotification(
        state.campaigns.first,
        title: 'Son 2 Saat!',
        body: 'Hafta Sonu %25 fırsatını kaçırma',
      ),
      isNull,
    );
    await Future<void>.delayed(Duration.zero);

    expect(state.campaigns.first.notifyCount, 2);
    expect(state.notifications.length, 2);
    expect(state.notifications.first.title, 'Son 2 Saat!');

    state.markAllNotificationsRead();
    expect(state.unreadNotificationCount, 0);
  });

  test('Admin menü kategorisi ekleyip silebilir', () async {
    final state = AppState();
    addTearDown(state.dispose);

    expect(await state.quickSignIn(admin: true), isNull);
    await Future<void>.delayed(Duration.zero);

    final before = categories.length;
    expect(
      await state.addCategory(
        name: 'Matcha Bar',
        tagline: 'Taze Japon matcha çeşitleri',
        iconKey: 'drink',
        customizable: true,
      ),
      isNull,
    );
    await Future<void>.delayed(Duration.zero);
    expect(categories.length, before + 1);
    final added = categories.last;
    expect(added.name, 'Matcha Bar');

    expect(await state.deleteCategory(added.id), isNull);
    await Future<void>.delayed(Duration.zero);
    expect(categories.length, before);
  });

  test('Kahve çekirdeği ile ödeme ve admin kuponlu ürün seçimi çalışır', () async {
    final state = AppState();
    addTearDown(state.dispose);

    expect(await state.quickSignIn(admin: true), isNull);
    await Future<void>.delayed(Duration.zero);

    final coffees = state.allProducts.where(AppState.isCoffee).toList();
    final firstCoffee = coffees.first;
    final secondCoffee = coffees[1];

    // Admin sadece ilk kahveyi kuponla alınabilir yapsın
    expect(await state.setRewardProductIds({firstCoffee.id}), isNull);
    await Future<void>.delayed(Duration.zero);
    expect(state.isRewardEligible(firstCoffee), isTrue);
    expect(state.isRewardEligible(secondCoffee), isFalse);

    // 5 kahve alıp 1 kupon kazan
    state.addToCart(CartLine(product: firstCoffee, quantity: 5));
    state.placeOrder(type: OrderType.takeaway, payment: PaymentMethod.cash);
    expect(state.freeCoffees, 1);

    // Kuponlu olmayan kahve sepetteyken indirim 0
    state.addToCart(CartLine(product: secondCoffee));
    expect(state.rewardDiscount, 0);
    state.changeQuantity(state.cart.first, -1);

    // Kuponlu kahve + ekstra eklendiğinde kalan tutar > 0 olur
    state.addToCart(
      CartLine(
        product: firstCoffee,
        extras: {drinkExtras.first.id},
      ),
    );
    expect(state.rewardDiscount, firstCoffee.price);
    state.redeemReward = true;
    expect(state.cartPayable, drinkExtras.first.price);

    // Ekstra varken doğrudan beans ile tamamlanamaz, diğer 3 seçenekle tamamlanır
    expect(
      () => state.placeOrder(
        type: OrderType.takeaway,
        payment: PaymentMethod.beans,
      ),
      throwsArgumentError,
    );
    final order = state.placeOrder(
      type: OrderType.takeaway,
      payment: PaymentMethod.card,
    );
    expect(order.discount, firstCoffee.price);
    expect(order.total, drinkExtras.first.price);
    expect(state.freeCoffees, 0);

    // Kahve dışı ürün de (ör. tatlı) kupona açılabilir; kahvelerde boylar ürün bazlı seçilir
    final nonCoffee = state.allProducts.firstWhere((p) => !AppState.isCoffee(p));
    expect(await state.toggleRewardProduct(nonCoffee), isNull);
    expect(
      await state.toggleRewardProductSize(firstCoffee, DrinkSize.large),
      isNull,
    );
    await Future<void>.delayed(Duration.zero);
    expect(state.isRewardEligible(nonCoffee), isTrue);
    expect(state.rewardSizesFor(firstCoffee), contains(DrinkSize.large));
  });

  test('Kayıtlı telefon bildirimleri kampanyalardan ayrı yönetilir', () async {
    final state = AppState();
    addTearDown(state.dispose);

    expect(await state.quickSignIn(admin: true), isNull);
    await Future<void>.delayed(Duration.zero);

    final initialSaved = state.savedNotifications.length;
    expect(
      await state.saveNotificationTemplate(
        title: 'Bugün 2 Kahve Alana 1\'i Bedava',
        body: 'Tüm kahvelerde geçerli',
        sendNow: false,
      ),
      isNull,
    );
    await Future<void>.delayed(Duration.zero);
    expect(state.savedNotifications.length, initialSaved + 1);
    expect(state.notifications.length, 0);

    // Kayıtlı bildirimi gönder
    expect(
      await state.sendSavedNotification(state.savedNotifications.first),
      isNull,
    );
    await Future<void>.delayed(Duration.zero);
    expect(state.notifications.length, 1);
    expect(state.savedNotifications.first.sentCount, 1);
  });

  testWidgets('Admin girişi telefon istemez ve kuponlu ürünler seçilebilir', (
    tester,
  ) async {
    final state = AppState();
    addTearDown(state.dispose);

    await tester.pumpWidget(KafeApp(state: state));
    await tester.pumpAndSettle();

    // Profil sekmesine git
    await tester.tap(find.text('Profil').first);
    await tester.pumpAndSettle();

    // Admin girişi düğmesine bas — telefon numarası sormadan AdminPanel açılmalı
    await tester.tap(find.text('Admin girişi'));
    await tester.pumpAndSettle();

    expect(find.text('Cep telefonu'), findsNothing);
    expect(find.text('Admin paneli'), findsOneWidget);

    // Bölüme kaydır, aç ve bir ürünün switch'ini değiştir
    final rewardHeader = find.text('Kahve çekirdeği ile alınabilen ürünler');
    await tester.scrollUntilVisible(rewardHeader, 300);
    expect(rewardHeader, findsOneWidget);
    await tester.tap(rewardHeader);
    await tester.pumpAndSettle();

    final switches = find.byType(Switch);
    await tester.scrollUntilVisible(switches.first, 200);
    final beforeCount = state.rewardEligibleProductIds.length;
    await tester.tap(switches.first);
    await tester.pumpAndSettle();
    expect(state.rewardEligibleProductIds.length, isNot(beforeCount));
  });

  test('Her ürüne özel boyut eklenebilir ve kupona bağlanabilir', () async {
    final state = AppState();
    addTearDown(state.dispose);

    expect(await state.quickSignIn(admin: true), isNull);
    await Future<void>.delayed(Duration.zero);

    final nonCoffee = state.allProducts.firstWhere((p) => !AppState.isCoffee(p));
    expect(
      await state.editProduct(
        nonCoffee,
        price: 180,
        sizes: const [
          ('Küçük boy', 180),
          ('Orta boy', 240),
          ('2 Kişilik', 360),
        ],
      ),
      isNull,
    );
    await Future<void>.delayed(Duration.zero);

    final updated = state.allProducts.firstWhere((p) => p.id == nonCoffee.id);
    expect(updated.availableSizes.length, 3);
    expect(updated.availableSizes.last.name, '2 Kişilik');
    expect(updated.availableSizes.last.price, 360);

    // Ürünü kupona aç ve '2 Kişilik' boyunu da kupona dahil et
    expect(await state.toggleRewardProduct(updated), isNull);
    expect(
      await state.toggleRewardProductSizeName(updated, '2 Kişilik'),
      isNull,
    );
    expect(state.rewardSizeNamesFor(updated), contains('2 Kişilik'));

    // Sepette '2 Kişilik' boyu seçilince kupon indirimi 360 TL olarak çalışır
    final coffee = state.allProducts.firstWhere(AppState.isCoffee);
    state.addToCart(CartLine(product: coffee, quantity: 5));
    state.placeOrder(type: OrderType.takeaway, payment: PaymentMethod.cash);
    expect(state.freeCoffees, 1);

    state.addToCart(
      CartLine(product: updated, selectedSize: updated.availableSizes.last),
    );
    expect(state.rewardDiscount, 360);
  });

  testWidgets('Telefon ekranında (375x812) taşma olmadan render olur', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final state = AppState();
    addTearDown(state.dispose);

    await tester.pumpWidget(KafeApp(state: state));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    // Profil -> Admin girişi -> AdminPanel
    await tester.tap(find.text('Profil').first);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Admin girişi'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    // Kuponlu ürünler bölümünü aç
    final rewardHeader = find.text('Kahve çekirdeği ile alınabilen ürünler');
    await tester.scrollUntilVisible(rewardHeader, 300);
    await tester.tap(rewardHeader);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
