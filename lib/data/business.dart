import 'menu.dart';

/// İşletme bilgileri: aktif seçili kafe markasından okunur.
/// Vergi levhası alanları PayTR başvurusu öncesinde doldurulmalıdır.
abstract final class Business {
  static String get brand => activeCafeBrand.name;
  static String get legalName => activeCafeBrand.legalName;
  static const taxOffice = '[Vergi dairesi]';
  static const taxNumber = '[Vergi / T.C. kimlik no]';

  static String get address => activeCafeBrand.address;
  static String get phone => activeCafeBrand.phone;
  static String get email => activeCafeBrand.email;
  static String get hours => activeCafeBrand.hours;
  static String get about => activeCafeBrand.about;

  /// Tüm bilgiler girildi mi? (Testler ve geliştirici uyarısı için.)
  static bool get complete => ![
    legalName,
    taxOffice,
    taxNumber,
    address,
    phone,
    email,
    hours,
  ].any((v) => v.startsWith('['));
}

/// Fiyatların yanında gösterilen yasal ibare.
const vatNote = 'Fiyatlarımıza KDV dahildir.';

/// Hizmet türü: ana sayfada ve sözleşmede kullanılır.
const serviceDescription =
    'Siparişinizi uygulama üzerinden verip masanızda (masaya sipariş) ya da '
    'kasadan (gel-al) teslim alabilirsiniz. Uygulama üzerinden adrese paket '
    'servis yapılmamaktadır.';
