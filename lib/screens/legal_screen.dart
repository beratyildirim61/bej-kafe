import 'package:flutter/material.dart';

import '../data/business.dart';
import 'profile_screen.dart' show NarrowPage;

/// Sitenin altında ve profilde bağlantısı bulunan 4 yasal sayfa. Web'de
/// doğrudan adresle de açılır (ör. `/#/iptal-iade`).
enum LegalPage {
  contact('/iletisim', 'İletişim & Hakkımızda', Icons.storefront_rounded),
  distanceSales(
    '/mesafeli-satis-sozlesmesi',
    'Mesafeli Satış Sözleşmesi',
    Icons.description_outlined,
  ),
  privacy(
    '/gizlilik-kvkk',
    'Gizlilik ve KVKK Politikası',
    Icons.shield_outlined,
  ),
  refund('/iptal-iade', 'İptal ve İade Koşulları', Icons.undo_rounded);

  const LegalPage(this.route, this.title, this.icon);
  final String route;
  final String title;
  final IconData icon;

  static Map<String, WidgetBuilder> get routes => {
    for (final p in values) p.route: (_) => LegalScreen(page: p),
  };
}

/// Başlık ve paragraflardan oluşan bölüm.
typedef _Section = (String?, List<String>);

class LegalScreen extends StatelessWidget {
  const LegalScreen({super.key, required this.page});
  final LegalPage page;

  List<_Section> get _sections => switch (page) {
    LegalPage.contact => _contact,
    LegalPage.distanceSales => _distanceSales,
    LegalPage.privacy => _privacy,
    LegalPage.refund => _refund,
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(page.title)),
      body: NarrowPage(
        maxWidth: 760,
        children: [
          Text(page.title, style: theme.textTheme.headlineSmall),
          const SizedBox(height: 4),
          Text(
            Business.brand,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          for (final (title, paragraphs) in _sections) ...[
            const SizedBox(height: 20),
            if (title != null) ...[
              Text(title, style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
            ],
            for (final p in paragraphs)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: SelectableText(
                  p,
                  style: theme.textTheme.bodyMedium?.copyWith(height: 1.5),
                ),
              ),
          ],
          const SizedBox(height: 24),
          const LegalFooter(),
        ],
      ),
    );
  }
}

List<String> get _seller => [
  'Unvan: ${Business.legalName}',
  'Tabela adı: ${Business.brand}',
  'Adres: ${Business.address}',
  'Telefon: ${Business.phone}',
  'E-posta: ${Business.email}',
  'Vergi dairesi / no: ${Business.taxOffice} / ${Business.taxNumber}',
];

List<_Section> get _contact => <_Section>[
  (
    'Hakkımızda',
    [
      Business.about,
      serviceDescription,
    ],
  ),
  ('İletişim bilgileri', _seller),
  ('Çalışma saatleri', [Business.hours]),
];

List<_Section> get _distanceSales => <_Section>[
  (
    'Madde 1 – Taraflar',
    [
      'SATICI',
      ..._seller,
      'ALICI: ${Business.brand} uygulaması veya internet sitesi üzerinden '
          'sipariş veren kişi. Alıcının bilgileri sipariş sırasında verdiği '
          'telefon numarası ve sipariş bilgileridir.',
    ],
  ),
  (
    'Madde 2 – Konu',
    [
      'Bu sözleşme, Alıcı\'nın Satıcı\'ya ait uygulama/internet sitesi '
          'üzerinden elektronik ortamda sipariş verdiği ürünlerin satışı ve '
          'teslimiyle ilgili olarak 6502 sayılı Tüketicinin Korunması Hakkında '
          'Kanun ve Mesafeli Sözleşmeler Yönetmeliği uyarınca tarafların hak ve '
          'yükümlülüklerini düzenler.',
    ],
  ),
  (
    'Madde 3 – Ürün ve fiyat bilgileri',
    [
      'Siparişe konu ürünlerin adı, adedi, seçilen boy ve ekstraları ile '
          'toplam tutar, ödeme adımından önce sipariş özetinde gösterilir. '
          '$vatNote',
      'Siparişin onaylandığı andaki fiyatlar geçerlidir.',
    ],
  ),
  (
    'Madde 4 – Ödeme',
    [
      'Ödeme, online ödemede kredi/banka kartıyla PayTR Ödeme ve Elektronik '
          'Para Kuruluşu A.Ş. altyapısı üzerinden; diğer yöntemlerde kafede '
          'nakit, kart veya yemek kartıyla yapılır.',
      'Kart bilgileri Satıcı tarafından görülmez ve saklanmaz; ödeme sayfası '
          'PayTR tarafından sunulur.',
    ],
  ),
  (
    'Madde 5 – Teslimat',
    [
      serviceDescription,
      'Ürünler sipariş onaylandıktan sonra hazırlanır ve Alıcı\'ya kafede '
          'teslim edilir. Gel-al siparişlerinde Alıcı isterse teslim saati seçer.',
    ],
  ),
  (
    'Madde 6 – Cayma hakkı',
    [
      'Mesafeli Sözleşmeler Yönetmeliği\'nin 15. maddesinin (1) fıkrasının '
          '(c) bendi uyarınca çabuk bozulabilen veya son kullanma tarihi '
          'geçebilecek malların teslimine ilişkin sözleşmelerde cayma hakkı '
          'kullanılamaz. Siparişler yiyecek ve içecek olduğundan teslim '
          'alınan ürünlerde cayma hakkı yoktur.',
      'Siparişin iptali ve ücret iadesi "İptal ve İade Koşulları" '
          'sayfasındaki kurallara tabidir.',
    ],
  ),
  (
    'Madde 7 – Uyuşmazlıkların çözümü',
    [
      'Bu sözleşmeden doğan uyuşmazlıklarda, Ticaret Bakanlığınca her yıl '
          'belirlenen parasal sınırlar dahilinde Alıcı\'nın veya Satıcı\'nın '
          'yerleşim yerindeki Tüketici Hakem Heyetleri, bu sınırları aşan '
          'durumlarda Tüketici Mahkemeleri yetkilidir.',
    ],
  ),
  (
    'Madde 8 – Yürürlük',
    [
      'Alıcı, siparişi onaylayarak bu sözleşmenin tüm koşullarını okuyup '
          'kabul etmiş sayılır. Sözleşme, siparişin onaylandığı anda yürürlüğe '
          'girer.',
    ],
  ),
];

List<_Section> get _privacy => <_Section>[
  (
    null,
    [
      'Bu metin, 6698 sayılı Kişisel Verilerin Korunması Kanunu ("KVKK") '
          'kapsamında, veri sorumlusu sıfatıyla ${Business.legalName} '
          '(${Business.brand}) tarafından hazırlanmıştır.',
    ],
  ),
  (
    'İşlenen kişisel veriler',
    [
      'Kimlik/iletişim: giriş için kullandığınız cep telefonu numarası.',
      'Sipariş bilgileri: sipariş içeriği, masa numarası veya gel-al teslim '
          'saati, sipariş notu, sipariş tutarı ve tarihi.',
      'Ödeme bilgileri: online ödemede yalnızca ödeme işlem numarası ve '
          'sonucu. Kart numarası ve diğer kart bilgileri PayTR tarafından '
          'işlenir; Satıcı tarafından görülmez ve saklanmaz.',
    ],
  ),
  (
    'İşleme amaçları ve hukuki sebepler',
    [
      'Verileriniz; giriş yapmanızı sağlamak, siparişinizi almak, hazırlamak '
          've teslim etmek, ödemeyi almak, kampanyaları (çekirdek kampanyası) '
          'uygulamak ve yasal yükümlülükleri yerine getirmek amacıyla işlenir.',
      'Hukuki sebepler: sözleşmenin kurulması ve ifası (KVKK m. 5/2-c), '
          'hukuki yükümlülüğün yerine getirilmesi (m. 5/2-ç) ve meşru menfaat '
          '(m. 5/2-f).',
    ],
  ),
  (
    'Aktarım',
    [
      'Verileriniz yalnızca yukarıdaki amaçlarla; ödeme için PayTR\'ye, '
          'uygulamanın barındırıldığı Google Firebase altyapısına ve kanunen '
          'yetkili kamu kurumlarına aktarılabilir. Firebase sunucuları yurt '
          'dışında bulunabileceğinden bu aktarım KVKK m. 9\'a uygun olarak '
          'yapılır.',
      'Verileriniz pazarlama amacıyla üçüncü kişilere satılmaz veya '
          'paylaşılmaz.',
    ],
  ),
  (
    'Güvenlik ve saklama süresi',
    [
      'Giriş tek kullanımlık SMS koduyla yapılır; şifre tutulmaz. Veriler '
          'şifreli bağlantı (HTTPS) üzerinden iletilir ve erişim yetkiyle '
          'sınırlandırılır.',
      'Veriler, ilgili mevzuatta öngörülen süreler (ör. vergi mevzuatı) ve '
          'işleme amacının gerektirdiği süre boyunca saklanır, sonra silinir, '
          'yok edilir veya anonim hale getirilir.',
    ],
  ),
  (
    'Haklarınız',
    [
      'KVKK m. 11 uyarınca verilerinizin işlenip işlenmediğini öğrenme, bilgi '
          'talep etme, amacına uygun kullanılıp kullanılmadığını öğrenme, '
          'aktarıldığı kişileri bilme, düzeltilmesini, silinmesini veya yok '
          'edilmesini isteme, itiraz etme ve zararın giderilmesini talep etme '
          'haklarına sahipsiniz.',
      'Başvurularınızı ${Business.email} adresine e-posta ile veya '
          '${Business.address} adresine yazılı olarak iletebilirsiniz. '
          'Başvurular en geç 30 gün içinde ücretsiz yanıtlanır.',
    ],
  ),
];

List<_Section> get _refund => <_Section>[
  (
    'İptal',
    [
      'Hazırlanmaya başlanmamış siparişler iptal edilebilir. İptal için '
          'kasaya veya ${Business.phone} numarasına sipariş bilgilerinizle '
          'başvurabilirsiniz.',
      'Hazırlanmaya başlanmış siparişler iptal edilemez.',
    ],
  ),
  (
    'Cayma hakkı',
    [
      'Gıda güvenliği nedeniyle teslim alınan sıcak/soğuk içecek ve '
          'yiyeceklerde cayma hakkı kullanılamaz (Mesafeli Sözleşmeler '
          'Yönetmeliği m. 15/1-c).',
    ],
  ),
  (
    'Hatalı veya eksik ürün',
    [
      'Siparişinizden farklı, eksik ya da kusurlu bir ürün teslim edildiyse '
          'teslim sırasında kasaya bildirmeniz halinde ürün yenisiyle '
          'değiştirilir veya bedeli iade edilir.',
    ],
  ),
  (
    'İade yöntemi',
    [
      'Online ödenen siparişlerin iadesi, ödemenin yapıldığı karta PayTR '
          'üzerinden yapılır. Tutarın kartınıza yansıma süresi bankanıza göre '
          'değişebilir. Kafede yapılan ödemelerin iadesi kasada, ödeme '
          'yöntemiyle aynı şekilde yapılır.',
    ],
  ),
];

/// Sayfa altı: 4 yasal bağlantı, KDV ibaresi ve işletme adı.
class LegalFooter extends StatelessWidget {
  const LegalFooter({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(),
        const SizedBox(height: 8),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 4,
          runSpacing: 0,
          children: [
            for (final p in LegalPage.values)
              TextButton(
                onPressed: () => Navigator.of(context).pushNamed(p.route),
                child: Text(p.title),
              ),
          ],
        ),
        const SizedBox(height: 4),
        Text(vatNote, textAlign: TextAlign.center, style: muted),
        const SizedBox(height: 2),
        Text(
          '© ${DateTime.now().year} ${Business.brand} · ${Business.legalName}',
          textAlign: TextAlign.center,
          style: muted,
        ),
      ],
    );
  }
}
