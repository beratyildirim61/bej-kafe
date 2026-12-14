import 'package:flutter/material.dart';

import 'menu.dart';

/// Bej kafe marka ve tema yapılandırması.
class CafeBrand {
  const CafeBrand({
    required this.id,
    required this.layoutVariant,
    required this.name,
    required this.tagline,
    required this.concept,
    required this.monogram,
    required this.icon,
    required this.searchHint,
    required this.accent,
    required this.darkAccent,
    required this.ink,
    required this.surfaceLight,
    required this.surfaceDark,
    required this.cardGradientStart,
    required this.cardGradientEnd,
    required this.radius,
    required this.loyaltyBadge,
    required this.loyaltyTitle,
    required this.loyaltySubtitle,
    required this.loyaltyAction,
    required this.legalName,
    required this.address,
    required this.phone,
    required this.email,
    required this.hours,
    required this.about,
    this.logoAsset,
    required this.categories,
    required this.products,
  });

  final String id;
  final int layoutVariant;
  final String name;
  final String tagline;
  final String concept;
  final String monogram;
  final IconData icon;
  final String searchHint;
  final String? logoAsset;

  final Color accent;
  final Color darkAccent;
  final Color ink;
  final Color surfaceLight;
  final Color surfaceDark;
  final Color cardGradientStart;
  final Color cardGradientEnd;
  final double radius;

  final String loyaltyBadge;
  final String loyaltyTitle;
  final String loyaltySubtitle;
  final String loyaltyAction;

  final String legalName;
  final String address;
  final String phone;
  final String email;
  final String hours;
  final String about;

  final List<Category> categories;
  final List<Product> products;
}

/// Bej — Rize Patisserie, Bakery & Coffee.
final CafeBrand bejBrand = CafeBrand(
  id: 'bej',
  layoutVariant: 0,
  name: 'Bej',
  tagline: 'Rize’de sıcak dokular, artizan fırın, nitelikli kahve ve mutfak',
  concept: 'Patisserie · Bakery · Rize',
  monogram: 'BJ',
  icon: Icons.coffee_rounded,
  searchHint: 'Latte, kruvasan, pizza, makarna ara…',
  logoAsset: 'assets/images/bej_logo_gold.png',
  accent: const Color(0xFF465F3D),
  darkAccent: const Color(0xFFD9B675),
  ink: const Color(0xFF2B231D),
  surfaceLight: const Color(0xFFF6EFE6),
  surfaceDark: const Color(0xFF161814),
  cardGradientStart: const Color(0xFF394E32),
  cardGradientEnd: const Color(0xFF546E49),
  radius: 18,
  loyaltyBadge: 'BEJ CLUB',
  loyaltyTitle: 'Her 5 kahveye\n1 imza kahve ikram!',
  loyaltySubtitle: 'Aldığın her kahve 1 çekirdek kazandırır.',
  loyaltyAction: 'Kahve seç',
  legalName: 'Bej Patisserie & Bakery Gıda Ltd. Şti.',
  address: 'Merkez Mah. Atatürk Cad., Rize',
  phone: '+90 464 555 01 01',
  email: 'merhaba@bejbakeryrize.com',
  hours: 'Her gün 08:00–23:30',
  about:
      'Bej (@bejbakeryrize); Rize’de sıcak bohem mimarisi, günlük taze artizan fırın lezzetleri, nitelikli kahveleri ve özenle hazırlanan mutfağıyla günün her saatine eşlik eden bir buluşma noktasıdır.',
  categories: const [
    Category(
      id: 'kahve',
      name: 'Nitelikli Kahve',
      tagline: 'Sıcak espresso ve özel demlemeler',
      icon: Icons.coffee_rounded,
      customizable: true,
    ),
    Category(
      id: 'soguk',
      name: 'Soğuk Kahveler',
      tagline: 'Cold brew ve buzlu imza içecekler',
      icon: Icons.ac_unit_rounded,
      customizable: true,
    ),
    Category(
      id: 'firin',
      name: 'Patisserie & Fırın',
      tagline: 'Kruvasan, cheesecake ve günlük tatlılar',
      icon: Icons.bakery_dining_rounded,
    ),
    Category(
      id: 'mutfak',
      name: 'Mutfak & Makarna',
      tagline: 'Artizan pizza ve taze makarnalar',
      icon: Icons.restaurant_rounded,
    ),
  ],
  products: const [
    Product('kahve', 'Bej Signature Latte', 215, largePrice: 245, popular: true),
    Product('kahve', 'Flat White', 195, largePrice: 225, popular: true),
    Product('kahve', 'Etiyopya V60 Demleme', 210),
    Product('kahve', 'Cortado', 175),
    Product('kahve', 'Double Espresso', 145),
    Product('soguk', 'Iced Bej Vanilla Latte', 225, largePrice: 255, popular: true),
    Product('soguk', '18 Saat Cold Brew', 195, largePrice: 230),
    Product('soguk', 'Iced Spanish Latte', 225, largePrice: 255),
    Product('soguk', 'Espresso Tonic', 210),
    Product('firin', 'Tereyağlı Artizan Kruvasan', 195, popular: true),
    Product('firin', 'Antep Fıstıklı Kruvasan', 270, popular: true),
    Product('firin', 'San Sebastian Cheesecake', 320, popular: true),
    Product('firin', 'Bademli Fransız Tart', 235),
    Product('mutfak', 'Margherita Artizan Pizza', 360, popular: true),
    Product('mutfak', 'Trüflü Mantarlı Pizza', 410),
    Product('mutfak', 'Pesto Fesleğenli Tagliatelle', 345, popular: true),
    Product('mutfak', 'Kremalı Tavuklu Penne', 355),
  ],
);

/// Uygulamanın tek markası: Bej.
final List<CafeBrand> cafeBrands = [bejBrand];
