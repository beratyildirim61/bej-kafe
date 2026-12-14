import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../data/menu.dart';
import '../state/app_state.dart';
import '../state/image_compressor.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'campaign_admin.dart';
import 'profile_screen.dart';

/// Galeriden resim seçer (küçültülmüş JPEG). Testlerde değiştirilebilir.
Future<Uint8List?> Function() pickMenuImage = () async {
  final f = await ImagePicker().pickImage(
    source: ImageSource.gallery,
    maxWidth: 1200,
    maxHeight: 1200,
    imageQuality: 75,
  );
  return f?.readAsBytes();
};

/// Galeriden resim seçer ve otomatik olarak sıkıştırır (3–4 MB → ~100–180 KB).
/// Sorun olursa kullanıcıya gösterilecek hatayı döner.
Future<({Uint8List? bytes, int? originalLength, String? error})> _pick() async {
  try {
    final raw = await pickMenuImage();
    if (raw == null) {
      return (bytes: null, originalLength: null, error: null);
    }
    final compressed = await compressMenuImage(raw);
    return (
      bytes: compressed,
      originalLength: raw.length,
      error: validateImageBytes(compressed),
    );
  } on PlatformException catch (e) {
    return (
      bytes: null,
      originalLength: null,
      error: e.code.contains('denied')
          ? 'Fotoğraflara erişim izni verilmedi (Ayarlar > Kafe)'
          : 'Resim seçilemedi',
    );
  }
}

/// Admin paneli: her kategori ayrı kartta, sağında "+" (ürün ekle) düğmesi.
class AdminPanel extends StatelessWidget {
  const AdminPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = AppScope.of(context);

    if (!state.isAdmin) {
      return Scaffold(
        appBar: AppBar(title: const Text('Admin paneli')),
        body: const Center(child: Text('Bu sayfa için admin yetkisi gerekli')),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Admin paneli')),
      body: NarrowPage(
        maxWidth: 720,
        children: [
          const AdminCampaignsSection(),
          const SizedBox(height: 16),
          const AdminNotificationsSection(),
          const SizedBox(height: 16),
          const _AdminRewardCoffeesSection(),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Menü kategorileri',
                      style: theme.textTheme.titleLarge,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Kategori ekle, sil veya + ile ürün ekle.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              FilledButton.tonalIcon(
                onPressed: () async {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (_) => const _AddCategoryDialog(),
                  );
                  if (ok == true && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Yeni kategori eklendi')),
                    );
                  }
                },
                icon: const Icon(Icons.create_new_folder_rounded, size: 18),
                label: const Text('Kategori ekle'),
              ),
            ],
          ),
          const SizedBox(height: 14),
          for (final c in categories)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _CategoryCard(
                category: c,
                items: productsIn(c.id, state.allProducts),
              ),
            ),
        ],
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({required this.category, required this.items});
  final Category category;
  final List<Product> items;

  Future<void> _rename(BuildContext context) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _RenameDialog(category: category),
    );
    if (name == null || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final err = await AppScope.read(context).renameCategory(category.id, name);
    messenger.showSnackBar(
      SnackBar(content: Text(err ?? 'Kategori adı güncellendi')),
    );
  }

  Future<void> _image(BuildContext context) async {
    final state = AppScope.read(context);
    final has = state.hasCategoryImage(category.id);
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text('${category.name} resmi'),
              subtitle: const Text(
                'Resmi olmayan ürünlerde de bu resim görünür.',
              ),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_rounded),
              title: Text(has ? 'Resmi değiştir' : 'Galeriden resim seç'),
              onTap: () => Navigator.pop(ctx, 'pick'),
            ),
            if (has)
              ListTile(
                leading: const Icon(Icons.delete_outline_rounded),
                title: const Text('Resmi kaldır'),
                onTap: () => Navigator.pop(ctx, 'remove'),
              ),
          ],
        ),
      ),
    );
    if (action == null || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    String? err;
    String? sizeNote;
    if (action == 'remove') {
      err = await state.setCategoryImage(category.id, null);
    } else {
      final res = await _pick();
      if (res.error == null && res.bytes == null) return; // Vazgeçildi.
      err = res.error ?? await state.setCategoryImage(category.id, res.bytes);
      if (err == null && res.bytes != null && res.originalLength != null) {
        sizeNote = res.bytes!.length < res.originalLength!
            ? ' (${formatByteSize(res.originalLength!)} → ${formatByteSize(res.bytes!.length)})'
            : ' (${formatByteSize(res.bytes!.length)})';
      }
    }
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          err ??
              (action == 'remove'
                  ? 'Kategori resmi kaldırıldı'
                  : 'Kategori resmi güncellendi${sizeNote ?? ''}'),
        ),
      ),
    );
  }

  Future<void> _deleteCategory(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Kategoriyi sil'),
        content: Text(
          '"${category.name}" kategorisini menüden kaldırmak istiyor musun?'
          '${items.isEmpty ? '' : '\nBu kategoride ${items.length} ürün var.'}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
            ),
            child: const Text('Sil'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final err = await AppScope.read(context).deleteCategory(category.id);
    messenger.showSnackBar(
      SnackBar(content: Text(err ?? '"${category.name}" kategorisi silindi')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Material(
      color: scheme.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: Theme(
        // ExpansionTile'ın varsayılan çizgilerini kaldır.
        data: theme.copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.fromLTRB(12, 4, 8, 4),
          childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          controlAffinity: ListTileControlAffinity.leading,
          leading: Tooltip(
            message: '${category.name} resmini değiştir',
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => _image(context),
              child: SizedBox(
                width: 44,
                height: 44,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: MenuImage.category(category, radius: 12),
                    ),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          color: scheme.primary,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.photo_camera_rounded,
                          size: 11,
                          color: scheme.onPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          title: Text(
            category.name,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          subtitle: Text(
            category.renamed
                ? '${items.length} ürün · özgün adı: ${category.defaultName}'
                : '${items.length} ürün',
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: '${category.name} adını düzenle',
                onPressed: () => _rename(context),
                icon: const Icon(Icons.edit_rounded),
              ),
              IconButton(
                tooltip: '${category.name} kategorisini sil',
                onPressed: () => _deleteCategory(context),
                icon: Icon(
                  Icons.delete_outline_rounded,
                  color: scheme.error,
                ),
              ),
              IconButton.filled(
                tooltip: '${category.name} kategorisine ürün ekle',
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ProductFormScreen(category: category),
                  ),
                ),
                icon: const Icon(Icons.add_rounded),
              ),
            ],
          ),
          children: [for (final p in items) _AdminProductRow(product: p)],
        ),
      ),
    );
  }
}

class _AdminProductRow extends StatelessWidget {
  const _AdminProductRow({required this.product});
  final Product product;

  Future<void> _delete(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ürünü sil'),
        content: Text('“${product.name}” menüden kaldırılsın mı?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Brand.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sil'),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      final messenger = ScaffoldMessenger.of(context);
      final err = await AppScope.read(context).removeProduct(product);
      if (err != null) {
        messenger.showSnackBar(SnackBar(content: Text(err)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final extras = product.options
        .map((e) => '${e.name} +${formatPrice(e.price)}')
        .join(', ');
    final price = product.largePrice == null
        ? formatPrice(product.price)
        : '${formatPrice(product.price)} / ${formatPrice(product.largePrice!)}';

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) =>
              ProductFormScreen(category: product.category, product: product),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 6, 0, 6),
        child: Row(
          children: [
            SizedBox(
              width: 40,
              height: 40,
              child: MenuImage.product(product, radius: 10),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(product.name, style: theme.textTheme.bodyLarge),
                      if (product.custom)
                        Text(
                          'Yeni',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: scheme.secondary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      if (product.edited)
                        Text(
                          'Düzenlendi',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: Brand.red,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                    ],
                  ),
                  if (extras.isNotEmpty)
                    Text(
                      'Ekstralar: $extras',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              price,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            if (product.custom)
              IconButton(
                tooltip: '${product.name} ürününü sil',
                onPressed: () => _delete(context),
                icon: Icon(Icons.delete_outline_rounded, color: scheme.error),
              )
            else
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Icon(
                  Icons.chevron_right_rounded,
                  color: scheme.onSurfaceVariant,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Ekstra satırı için controller çifti.
class _ExtraRow {
  final name = TextEditingController();
  final price = TextEditingController();
  void dispose() {
    name.dispose();
    price.dispose();
  }
}

/// Ürün ekleme ([product] null) ya da mevcut ürünün fiyat/ekstralarını
/// düzenleme ekranı.
class ProductFormScreen extends StatefulWidget {
  const ProductFormScreen({super.key, required this.category, this.product});
  final Category category;
  final Product? product;

  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final List<_ExtraRow> _sizes = [];
  final List<_ExtraRow> _extras = [];
  bool _busy = false;
  String? _error;

  /// Yeni seçilen resim ve mevcut resmin kaldırılması.
  Uint8List? _picked;
  String? _pickedSizeNote;
  bool _removeImage = false;

  Product? get _editing => widget.product;

  Future<void> _pickImage() async {
    final res = await _pick();
    if (!mounted) return;
    setState(() {
      _error = res.error;
      if (res.error == null && res.bytes != null) {
        _picked = res.bytes;
        final orig = res.originalLength;
        _pickedSizeNote = orig != null && res.bytes!.length < orig
            ? 'Otomatik sıkıştırıldı: ${formatByteSize(orig)} → ${formatByteSize(res.bytes!.length)}'
            : 'Boyut: ${formatByteSize(res.bytes!.length)}';
        _removeImage = false;
      }
    });
  }

  /// Düzenlemede ad, boyutlar ya da ekstralar değişti mi?
  bool _fieldsChanged(Product p) {
    if (_name.text.trim() != p.name) return true;
    final nowSizes = [
      for (final s in _sizes) '${s.name.text.trim()}:${s.price.text.trim()}',
    ];
    final wasSizes = [
      for (final s in p.availableSizes) '${s.name}:${s.price}',
    ];
    if (nowSizes.join('|') != wasSizes.join('|')) return true;
    final now = [
      for (final e in _extras) '${e.name.text.trim()}:${e.price.text.trim()}',
    ];
    final was = [for (final e in p.options) '${e.name}:${e.price}'];
    return now.join('|') != was.join('|');
  }

  @override
  void initState() {
    super.initState();
    final p = _editing;
    if (p != null) {
      _name.text = p.name;
      for (final s in p.availableSizes.take(maxSizesPerProduct)) {
        _sizes.add(
          _ExtraRow()
            ..name.text = s.name
            ..price.text = '${s.price}',
        );
      }
      for (final x in p.options.take(maxExtrasPerProduct)) {
        _extras.add(
          _ExtraRow()
            ..name.text = x.name
            ..price.text = '${x.price}',
        );
      }
    } else if (widget.category.customizable) {
      for (final label in const ['Küçük boy', 'Orta boy', 'Büyük boy']) {
        _sizes.add(_ExtraRow()..name.text = label);
      }
    } else {
      _sizes.add(_ExtraRow()..name.text = 'Standart');
    }
  }

  @override
  void dispose() {
    _name.dispose();
    for (final s in _sizes) {
      s.dispose();
    }
    for (final e in _extras) {
      e.dispose();
    }
    super.dispose();
  }

  void _addSize() {
    if (_sizes.length >= maxSizesPerProduct) return;
    final suggested = switch (_sizes.length) {
      0 => 'Küçük boy',
      1 => 'Orta boy',
      2 => 'Büyük boy',
      _ => '',
    };
    setState(() => _sizes.add(_ExtraRow()..name.text = suggested));
  }

  void _removeSize(int i) {
    if (_sizes.length <= 1) return;
    final row = _sizes.removeAt(i);
    setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) => row.dispose());
  }

  void _addExtra() {
    if (_extras.length >= maxExtrasPerProduct) return;
    setState(() => _extras.add(_ExtraRow()));
  }

  void _removeExtra(int i) {
    final row = _extras.removeAt(i);
    setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) => row.dispose());
  }

  Future<void> _save() async {
    if (_busy) return;
    setState(() => _error = null);
    if (!(_form.currentState?.validate() ?? false)) return;
    setState(() => _busy = true);
    final state = AppScope.read(context);
    final sizes = [
      for (final s in _sizes) (s.name.text, int.parse(s.price.text.trim())),
    ];
    final extras = [
      for (final e in _extras) (e.name.text, int.parse(e.price.text.trim())),
    ];
    final basePrice = sizes.first.$2;
    final editing = _editing;
    var err = editing == null
        ? await state.addProduct(
            categoryId: widget.category.id,
            name: _name.text,
            price: basePrice,
            extras: extras,
            sizes: sizes,
          )
        : !_fieldsChanged(editing)
        ? null
        : await state.editProduct(
            editing,
            price: basePrice,
            extras: extras,
            sizes: sizes,
            name: _name.text,
          );
    if (err == null && (_picked != null || _removeImage)) {
      // Resim, ürün kimliğiyle (kategori/ad) ayrı kaydedilir.
      final target =
          editing ?? Product(widget.category.id, _name.text.trim(), 1);
      err = await state.setProductImage(target, _removeImage ? null : _picked);
      if (err != null && editing == null) {
        err = 'Ürün eklendi ama resim kaydedilemedi: $err';
      }
    }
    if (!mounted) return;
    if (err != null) {
      setState(() {
        _busy = false;
        _error = err;
      });
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    final name = _name.text.trim();
    Navigator.of(context).pop();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          editing == null
              ? '“$name” ${widget.category.name} kategorisine eklendi'
              : '“$name” güncellendi',
        ),
      ),
    );
  }

  Future<void> _reset() async {
    final p = _editing;
    if (p == null || _busy) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Varsayılana dön'),
        content: Text('“${p.name}” özgün fiyat ve ekstralarına dönsün mü?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Varsayılana dön'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _busy = true);
    final err = await AppScope.read(context).resetProduct(p);
    if (!mounted) return;
    if (err != null) {
      setState(() {
        _busy = false;
        _error = err;
      });
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    messenger.showSnackBar(
      SnackBar(content: Text('“${p.name}” varsayılana döndü')),
    );
  }

  Widget _imageField(BuildContext context) {
    final theme = Theme.of(context);
    final state = AppScope.of(context);
    final editing = _editing;
    final own = editing != null && state.hasProductImage(editing);
    final hasImage = _picked != null || (own && !_removeImage);
    final preview =
        _picked ??
        (_removeImage || editing == null ? null : state.productImage(editing));
    final note = _picked != null
        ? _pickedSizeNote
        : hasImage
        ? null
        : preview != null || state.hasCategoryImage(widget.category.id)
        ? 'Ürün resmi yok, kategori resmi gösterilir.'
        : 'Resim yoksa kategori ikonu gösterilir.';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 170,
          child: MenuImage(
            icon: widget.category.icon,
            radius: 18,
            bytes:
                preview ??
                (_removeImage ? null : state.categoryImage(widget.category.id)),
          ),
        ),
        if (note != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              note,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: _busy ? null : _pickImage,
              icon: const Icon(Icons.photo_library_rounded),
              label: Text(hasImage ? 'Resmi değiştir' : 'Resim ekle'),
            ),
            if (hasImage)
              TextButton.icon(
                onPressed: _busy
                    ? null
                    : () => setState(() {
                        _picked = null;
                        _pickedSizeNote = null;
                        _removeImage = own;
                      }),
                icon: const Icon(Icons.delete_outline_rounded),
                label: const Text('Resmi kaldır'),
              ),
          ],
        ),
      ],
    );
  }

  static final _digits = [
    FilteringTextInputFormatter.digitsOnly,
    LengthLimitingTextInputFormatter(6),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(_editing == null ? 'Ürün ekle' : 'Ürünü düzenle'),
        actions: [
          if (_editing?.edited ?? false)
            TextButton(
              onPressed: _busy ? null : _reset,
              child: const Text('Varsayılana dön'),
            ),
        ],
      ),
      body: Form(
        key: _form,
        child: LayoutBuilder(
          builder: (context, c) {
            final g = PageBody.gutter(c.maxWidth);
            return Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: 600 + g * 2),
                child: ListView(
                  padding: EdgeInsets.fromLTRB(g, 8, g, 24),
                  children: [
                    Row(
                      children: [
                        SizedBox(
                          width: 44,
                          height: 44,
                          child: MenuImage(
                            icon: widget.category.icon,
                            radius: 12,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            widget.category.name,
                            style: theme.textTheme.titleLarge,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _imageField(context),
                    const SizedBox(height: 20),
                    TextFormField(
                      controller: _name,
                      maxLength: maxNameLength,
                      textCapitalization: TextCapitalization.words,
                      validator: validateProductName,
                      decoration: InputDecoration(
                        labelText: 'Ürün adı',
                        hintText: 'Ör. Spanish Latte',
                        helperText: _editing?.renamed ?? false
                            ? 'Özgün adı: ${_editing!.defaultName}'
                            : null,
                        prefixIcon: const Icon(Icons.local_cafe_rounded),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Boyutlar & Fiyatlar',
                            style: theme.textTheme.titleMedium,
                          ),
                        ),
                        Text(
                          '${_sizes.length}/$maxSizesPerProduct',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Küçük boy, Orta boy, Büyük boy veya 2 Kişilik gibi istediğin boyları elle gir.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 10),
                    for (final (i, s) in _sizes.indexed)
                      Padding(
                        key: ObjectKey(s),
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 3,
                              child: TextFormField(
                                controller: s.name,
                                maxLength: 32,
                                textCapitalization: TextCapitalization.sentences,
                                validator: (v) => (v ?? '').trim().isEmpty
                                    ? 'Boy adı gir'
                                    : null,
                                decoration: InputDecoration(
                                  labelText: 'Boy ${i + 1}',
                                  hintText: 'Ör. Küçük boy',
                                  counterText: '',
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              flex: 2,
                              child: TextFormField(
                                controller: s.price,
                                keyboardType: TextInputType.number,
                                inputFormatters: _digits,
                                validator: validatePrice,
                                decoration: const InputDecoration(
                                  labelText: 'Fiyat',
                                  suffixText: '₺',
                                ),
                              ),
                            ),
                            if (_sizes.length > 1)
                              IconButton(
                                tooltip: 'Boyu kaldır',
                                onPressed: _busy ? null : () => _removeSize(i),
                                icon: const Icon(Icons.close_rounded),
                              ),
                          ],
                        ),
                      ),
                    if (_sizes.length < maxSizesPerProduct)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: OutlinedButton.icon(
                          onPressed: _busy ? null : _addSize,
                          icon: const Icon(Icons.add_rounded),
                          label: const Text('Yeni boy ekle'),
                        ),
                      ),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Ekstralar',
                            style: theme.textTheme.titleMedium,
                          ),
                        ),
                        Text(
                          '${_extras.length}/$maxExtrasPerProduct',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Ör. Extra shot 30 ₺, Yulaf sütü 30 ₺. Ücretsizse 0 yaz.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 12),
                    for (final (i, e) in _extras.indexed)
                      Padding(
                        key: ObjectKey(e),
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 3,
                              child: TextFormField(
                                controller: e.name,
                                maxLength: 40,
                                validator: validateExtraName,
                                decoration: InputDecoration(
                                  labelText: 'Ekstra ${i + 1} adı',
                                  counterText: '',
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              flex: 2,
                              child: TextFormField(
                                controller: e.price,
                                keyboardType: TextInputType.number,
                                inputFormatters: _digits,
                                validator: (v) =>
                                    validatePrice(v, allowZero: true),
                                decoration: const InputDecoration(
                                  labelText: 'Fiyat',
                                  suffixText: '₺',
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: 'Ekstra ${i + 1} kaldır',
                              onPressed: () => _removeExtra(i),
                              icon: const Icon(Icons.close_rounded),
                            ),
                          ],
                        ),
                      ),
                    OutlinedButton.icon(
                      onPressed: _extras.length >= maxExtrasPerProduct
                          ? null
                          : _addExtra,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 48),
                      ),
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Ekstra ekle'),
                    ),
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text(
                          _error!,
                          style: TextStyle(color: scheme.error),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLowest,
          border: Border(top: BorderSide(color: scheme.outlineVariant)),
        ),
        child: SafeArea(
          top: false,
          child: Align(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 632),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _busy ? null : _save,
                    child: _busy
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2.5),
                          )
                        : Text(
                            _editing == null
                                ? 'Ürünü kaydet'
                                : 'Değişiklikleri kaydet',
                          ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RenameDialog extends StatefulWidget {
  const _RenameDialog({required this.category});
  final Category category;

  @override
  State<_RenameDialog> createState() => _RenameDialogState();
}

class _RenameDialogState extends State<_RenameDialog> {
  late final _ctrl = TextEditingController(text: widget.category.name);
  final _form = GlobalKey<FormState>();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _save() {
    if (!(_form.currentState?.validate() ?? false)) return;
    Navigator.pop(context, _ctrl.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.category;
    return AlertDialog(
      title: const Text('Kategori adı'),
      content: Form(
        key: _form,
        child: TextFormField(
          controller: _ctrl,
          autofocus: true,
          maxLength: 40,
          textCapitalization: TextCapitalization.words,
          validator: validateCategoryName,
          onFieldSubmitted: (_) => _save(),
          decoration: InputDecoration(
            labelText: 'Ad',
            helperText: 'Özgün adı: ${c.defaultName}',
          ),
        ),
      ),
      actions: [
        if (c.renamed)
          TextButton(
            onPressed: () => Navigator.pop(context, c.defaultName),
            child: const Text('Varsayılana dön'),
          ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Vazgeç'),
        ),
        FilledButton(onPressed: _save, child: const Text('Kaydet')),
      ],
    );
  }
}

class _AddCategoryDialog extends StatefulWidget {
  const _AddCategoryDialog();

  @override
  State<_AddCategoryDialog> createState() => _AddCategoryDialogState();
}

class _AddCategoryDialogState extends State<_AddCategoryDialog> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _tagline = TextEditingController();
  String _iconKey = 'coffee';
  bool _customizable = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _tagline.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy) return;
    if (!(_form.currentState?.validate() ?? false)) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final err = await AppScope.read(context).addCategory(
      name: _name.text,
      tagline: _tagline.text,
      iconKey: _iconKey,
      customizable: _customizable,
    );
    if (!mounted) return;
    if (err != null) {
      setState(() {
        _busy = false;
        _error = err;
      });
      return;
    }
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return AlertDialog(
      title: const Text('Yeni menü kategorisi'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Form(
            key: _form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _name,
                  autofocus: true,
                  maxLength: 40,
                  textCapitalization: TextCapitalization.words,
                  validator: validateCategoryName,
                  onFieldSubmitted: (_) => _save(),
                  decoration: const InputDecoration(
                    labelText: 'Kategori adı',
                    hintText: 'Örn. Matcha & Özel İçecekler',
                    counterText: '',
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _tagline,
                  maxLength: 80,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Kısa açıklama (isteğe bağlı)',
                    hintText: 'Örn. Günlük taze hazırlanan özel lezzetler',
                    counterText: '',
                  ),
                ),
                const SizedBox(height: 14),
                Text('İkon', style: theme.textTheme.labelLarge),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final (key, label, icon) in categoryIconOptions)
                      ChoiceChip(
                        avatar: Icon(icon, size: 16),
                        label: Text(label),
                        selected: _iconKey == key,
                        onSelected: (_) => setState(() => _iconKey = key),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _customizable,
                  onChanged: _busy
                      ? null
                      : (v) => setState(() => _customizable = v),
                  title: const Text('Kahve / içecek ekstraları'),
                  subtitle: const Text('Süt, shot, şurup ve çekirdek kazandırır'),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 8),
                  Text(_error!, style: TextStyle(color: scheme.error)),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context, false),
          child: const Text('Vazgeç'),
        ),
        FilledButton(
          onPressed: _busy ? null : _save,
          child: const Text('Ekle'),
        ),
      ],
    );
  }
}

/// Admin paneli: "Kahve çekirdeği ile alınabilen ürünler" bölümü.
/// Tüm menü kategorileri ve ürünleriyle otomatik bağlıdır (sadece kahveler değil,
/// tatlı, fırın, yemek dahil her şey). Kahve/içecek ürünleri seçildiğinde her biri
/// için Küçük / Orta / Büyük boy seçenekleri ayrı ayrı açılır.
class _AdminRewardCoffeesSection extends StatelessWidget {
  const _AdminRewardCoffeesSection();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final state = AppScope.of(context);
    final all = state.allProducts;
    final eligible = state.rewardEligibleProductIds;

    return Material(
      color: scheme.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: Theme(
        data: theme.copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.fromLTRB(16, 6, 12, 6),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          leading: CircleAvatar(
            radius: 20,
            backgroundColor: scheme.primaryContainer,
            child: Icon(
              Icons.redeem_rounded,
              color: scheme.onPrimaryContainer,
            ),
          ),
          title: Text(
            'Kahve çekirdeği ile alınabilen ürünler',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          subtitle: Text(
            '${eligible.length} / ${all.length} ürün kuponla alınabilir · Tüm menüye bağlı',
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'Hızlı seçim:',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                TextButton(
                  onPressed: () => state.setRewardProductIds({
                    for (final p in all) p.id,
                  }),
                  child: const Text('Tüm menü'),
                ),
                TextButton(
                  onPressed: () => state.setRewardProductIds({
                    for (final p in all)
                      if (AppState.isCoffee(p)) p.id,
                  }),
                  child: const Text('Sadece kahveler'),
                ),
                TextButton(
                  onPressed: () => state.setRewardProductIds(const {}),
                  child: const Text('Temizle'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            for (final c in categories)
              Builder(
                builder: (context) {
                  final items = productsIn(c.id, all);
                  if (items.isEmpty) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              c.icon,
                              size: 16,
                              color: scheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              c.name,
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: scheme.onSurfaceVariant,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        for (final p in items)
                          _RewardProductRow(product: p),
                      ],
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _RewardProductRow extends StatelessWidget {
  const _RewardProductRow({required this.product});
  final Product product;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final state = AppScope.of(context);
    final enabled = state.isRewardEligible(product);
    final allowedSizeNames = state.rewardSizeNamesFor(product);
    final sizes = product.availableSizes;

    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: enabled
            ? scheme.primaryContainer.withValues(alpha: 0.28)
            : scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  product.name,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: enabled ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
              Text(
                formatPrice(product.price),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 6),
              Switch.adaptive(
                value: enabled,
                onChanged: (_) => state.toggleRewardProduct(product),
              ),
            ],
          ),
          if (enabled && sizes.length > 1)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final s in sizes)
                    FilterChip(
                      visualDensity: VisualDensity.compact,
                      selected: allowedSizeNames.contains(s.name),
                      label: Text('${s.name} · ${formatPrice(s.price)}'),
                      onSelected: (_) async {
                        final err = await state.toggleRewardProductSizeName(
                          product,
                          s.name,
                        );
                        if (err != null && context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(err)),
                          );
                        }
                      },
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
