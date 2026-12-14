import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../state/image_compressor.dart';
import '../theme.dart';
import '../widgets/campaign_carousel.dart';
import 'admin_panel.dart';
import 'profile_screen.dart';

// ------------------------------------------------ 1. KAMPANYALAR (Ana ekran afişleri)

/// Admin panelindeki "Kampanyalar" bölümü.
/// Ana ekranda kahve çekirdeklerinin üzerinde kayan büyük görsel/afişleri yönetir.
/// Bildirimlerden tamamen ayrıdır; yüklenen tüm görseller otomatik sıkıştırılır.
class AdminCampaignsSection extends StatelessWidget {
  const AdminCampaignsSection({super.key});

  Future<void> _openForm(BuildContext context, {Campaign? existing}) async {
    final msg = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _CampaignFormSheet(existing: existing),
    );
    if (msg != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final state = AppScope.of(context);
    final campaigns = state.campaigns;

    return Material(
      color: scheme.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: scheme.primaryContainer,
                  child: Icon(
                    Icons.burst_mode_rounded,
                    color: scheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Kampanyalar (Ana ekran görselleri)',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        '${campaigns.length} kampanya afişi · Görseller otomatik sıkıştırılır',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                FilledButton.icon(
                  onPressed: () => _openForm(context),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                  icon: const Icon(Icons.add_photo_alternate_rounded, size: 18),
                  label: const Text('Ekle'),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (campaigns.isEmpty)
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  'Kayıtlı kampanya görseli yok. "Ekle" düğmesiyle ana ekranda '
                  'kayan kampanya afişi ekleyebilirsin.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
              )
            else
              for (var i = 0; i < campaigns.length; i++) ...[
                if (i > 0) const SizedBox(height: 8),
                _SavedCampaignTile(
                  campaign: campaigns[i],
                  image: state.campaignImage(campaigns[i]),
                  onEdit: () => _openForm(context, existing: campaigns[i]),
                ),
              ],
          ],
        ),
      ),
    );
  }
}

class _SavedCampaignTile extends StatelessWidget {
  const _SavedCampaignTile({
    required this.campaign,
    required this.image,
    required this.onEdit,
  });

  final Campaign campaign;
  final Uint8List? image;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final palette =
        campaignPalettes[campaign.colorIndex % campaignPalettes.length];
    final label = campaign.title.isNotEmpty
        ? campaign.title
        : 'Görsel kampanya afişi';

    return Material(
      color: scheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onEdit,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: 68,
                  height: 50,
                  child: image != null
                      ? Image.memory(image!, fit: BoxFit.cover)
                      : DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [palette.$1, palette.$2],
                            ),
                          ),
                          child: const Icon(
                            Icons.local_offer_rounded,
                            color: Colors.white,
                            size: 22,
                          ),
                        ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (campaign.subtitle.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        campaign.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ] else
                      Text(
                        image != null ? 'Tam ekran görsel afiş' : 'Renkli kart',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
              Icon(Icons.edit_rounded, size: 18, color: scheme.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}

/// Ana ekran kampanya görseli / afişi ekleme ve düzenleme formu.
class _CampaignFormSheet extends StatefulWidget {
  const _CampaignFormSheet({this.existing});
  final Campaign? existing;

  @override
  State<_CampaignFormSheet> createState() => _CampaignFormSheetState();
}

class _CampaignFormSheetState extends State<_CampaignFormSheet> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _subtitle;
  late final TextEditingController _badge;
  late int _colorIndex;
  bool _busy = false;
  String? _error;
  Uint8List? _pickedImage;
  String? _pickedSizeNote;
  bool _removeImage = false;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _title = TextEditingController(text: e?.title ?? '');
    _subtitle = TextEditingController(text: e?.subtitle ?? '');
    _badge = TextEditingController(text: e?.badge ?? '');
    _colorIndex = e?.colorIndex ?? 0;
  }

  @override
  void dispose() {
    _title.dispose();
    _subtitle.dispose();
    _badge.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final raw = await pickMenuImage();
      if (raw == null || !mounted) return;
      final compressed = await compressMenuImage(raw);
      final err = validateImageBytes(compressed);
      if (!mounted) return;
      setState(() {
        _error = err;
        if (err == null) {
          _pickedImage = compressed;
          _removeImage = false;
          _pickedSizeNote = compressed.length < raw.length
              ? 'Otomatik sıkıştırıldı: ${formatByteSize(raw.length)} → ${formatByteSize(compressed.length)}'
              : 'Boyut: ${formatByteSize(compressed.length)}';
        }
      });
    } on Object {
      if (!mounted) return;
      setState(() => _error = 'Resim seçilemedi');
    }
  }

  Future<void> _save() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final err = await AppScope.read(context).saveCampaign(
      existingId: widget.existing?.id,
      title: _title.text,
      subtitle: _subtitle.text,
      badge: _badge.text,
      colorIndex: _colorIndex,
      imageBytes: _pickedImage,
      removeImage: _removeImage,
    );
    if (!mounted) return;
    if (err != null) {
      setState(() {
        _busy = false;
        _error = err;
      });
      return;
    }
    Navigator.pop(context, 'Kampanya afişi kaydedildi');
  }

  Future<void> _delete() async {
    final existing = widget.existing;
    if (existing == null || _busy) return;
    setState(() => _busy = true);
    final err = await AppScope.read(context).deleteCampaign(existing.id);
    if (!mounted) return;
    if (err != null) {
      setState(() {
        _busy = false;
        _error = err;
      });
      return;
    }
    Navigator.pop(context, 'Kampanya silindi');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final state = AppScope.of(context);
    final existingImg = widget.existing != null && !_removeImage
        ? state.campaignImage(widget.existing!)
        : null;
    final preview = _pickedImage ?? existingImg;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _isEditing ? 'Kampanya afişini düzenle' : 'Yeni kampanya afişi',
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                  if (_isEditing)
                    IconButton(
                      tooltip: 'Kampanyayı sil',
                      onPressed: _busy ? null : _delete,
                      icon: Icon(
                        Icons.delete_outline_rounded,
                        color: scheme.error,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              if (preview != null) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: AspectRatio(
                    aspectRatio: 16 / 9,
                    child: Image.memory(preview, fit: BoxFit.cover),
                  ),
                ),
                if (_pickedSizeNote != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      _pickedSizeNote!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                const SizedBox(height: 10),
              ],
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.tonalIcon(
                    onPressed: _busy ? null : _pickImage,
                    icon: const Icon(Icons.photo_library_rounded),
                    label: Text(
                      preview == null ? 'Kampanya görseli seç' : 'Görseli değiştir',
                    ),
                  ),
                  if (preview != null)
                    TextButton.icon(
                      onPressed: _busy
                          ? null
                          : () => setState(() {
                              _pickedImage = null;
                              _pickedSizeNote = null;
                              _removeImage = true;
                            }),
                      icon: const Icon(Icons.delete_outline_rounded),
                      label: const Text('Görseli kaldır'),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _title,
                textCapitalization: TextCapitalization.sentences,
                maxLength: 70,
                decoration: const InputDecoration(
                  labelText: 'Başlık (görsel varsa isteğe bağlı)',
                  hintText: 'Örn. Sabah Kahvesinde %20 İndirim',
                  counterText: '',
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _subtitle,
                textCapitalization: TextCapitalization.sentences,
                maxLines: 2,
                maxLength: 160,
                decoration: const InputDecoration(
                  labelText: 'Açıklama (isteğe bağlı)',
                  hintText: 'Örn. 11:00\'e kadar tüm filtre ve espresso çeşitlerinde',
                  counterText: '',
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _badge,
                textCapitalization: TextCapitalization.characters,
                maxLength: 24,
                decoration: const InputDecoration(
                  labelText: 'Etiket (isteğe bağlı)',
                  hintText: 'KAMPANYA, %20, YENİ',
                  counterText: '',
                ),
              ),
              const SizedBox(height: 12),
              Text('Arka plan rengi (görsel yoksa)', style: theme.textTheme.labelLarge),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (var i = 0; i < campaignPalettes.length; i++)
                    ChoiceChip(
                      avatar: CircleAvatar(
                        radius: 8,
                        backgroundColor: campaignPalettes[i].$2,
                      ),
                      label: Text(campaignPalettes[i].$4),
                      selected: _colorIndex == i,
                      onSelected: (_) => setState(() => _colorIndex = i),
                    ),
                ],
              ),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(_error!, style: TextStyle(color: scheme.error)),
              ],
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _busy ? null : _save,
                style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
                icon: _busy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save_rounded),
                label: const Text('Kampanyayı kaydet'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ------------------------------------------------ 2. BİLDİRİMLER (Telefon bildirimleri)

/// Admin panelindeki "Bildirimler" bölümü (Kampanyalardan tamamen ayrı).
/// Örn. "Bugün 2 kahve alana 1'i bedava" gibi yazılı telefon bildirimlerini
/// kaydeder; kayıtlıların sağındaki "Gönder" düğmesiyle gönderme ekranını açar.
class AdminNotificationsSection extends StatelessWidget {
  const AdminNotificationsSection({super.key});

  Future<void> _openForm(
    BuildContext context, {
    SavedNotification? existing,
  }) async {
    final msg = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _NotificationFormSheet(existing: existing),
    );
    if (msg != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    }
  }

  Future<void> _openSend(
    BuildContext context,
    SavedNotification template,
  ) async {
    final sent = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => NotificationSendScreen(template: template),
      ),
    );
    if (sent == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '"${template.title}" bildirimi uygulamadakilere gönderildi',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final state = AppScope.of(context);
    final saved = state.savedNotifications;

    return Material(
      color: scheme.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: scheme.secondaryContainer,
                  child: Icon(
                    Icons.notifications_active_rounded,
                    color: scheme.onSecondaryContainer,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Bildirimler (Telefon bildirimleri)',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        '${saved.length} kayıtlı bildirim · Sağdan anında gönder',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                FilledButton.icon(
                  onPressed: () => _openForm(context),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Yeni'),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (saved.isEmpty)
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  'Kayıtlı bildirim yok. "Yeni" düğmesiyle örn. "Bugün 2 kahve alana 1\'i bedava" '
                  'yazıp kaydedebilir ve uygulamadakilere gönderebilirsin.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
              )
            else
              for (var i = 0; i < saved.length; i++) ...[
                if (i > 0) const SizedBox(height: 8),
                _SavedNotificationTile(
                  template: saved[i],
                  onEdit: () => _openForm(context, existing: saved[i]),
                  onSend: () => _openSend(context, saved[i]),
                ),
              ],
          ],
        ),
      ),
    );
  }
}

class _SavedNotificationTile extends StatelessWidget {
  const _SavedNotificationTile({
    required this.template,
    required this.onEdit,
    required this.onSend,
  });

  final SavedNotification template;
  final VoidCallback onEdit;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Material(
      color: scheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onEdit,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
          child: Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: Brand.ink,
                child: const Icon(
                  Icons.campaign_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      template.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      template.body,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      template.sentCount > 0 && template.lastSentAt != null
                          ? '${template.sentCount} kez gönderildi · ${formatClock(template.lastSentAt!)}'
                          : 'Kayıtlı · Henüz gönderilmedi',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: scheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.tonalIcon(
                onPressed: onSend,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 40),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                ),
                icon: const Icon(Icons.send_rounded, size: 16),
                label: const Text('Gönder'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Yeni telefon bildirimi yazma, kaydetme ve isteğe bağlı anında gönderme formu.
class _NotificationFormSheet extends StatefulWidget {
  const _NotificationFormSheet({this.existing});
  final SavedNotification? existing;

  @override
  State<_NotificationFormSheet> createState() => _NotificationFormSheetState();
}

class _NotificationFormSheetState extends State<_NotificationFormSheet> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _body;
  bool _sendNow = true;
  bool _busy = false;
  String? _error;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    _title = TextEditingController(text: widget.existing?.title ?? '');
    _body = TextEditingController(text: widget.existing?.body ?? '');
    _sendNow = !_isEditing;
  }

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy) return;
    if (!(_form.currentState?.validate() ?? false)) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final err = await AppScope.read(context).saveNotificationTemplate(
      existingId: widget.existing?.id,
      title: _title.text,
      body: _body.text,
      sendNow: _sendNow,
    );
    if (!mounted) return;
    if (err != null) {
      setState(() {
        _busy = false;
        _error = err;
      });
      return;
    }
    Navigator.pop(
      context,
      _sendNow
          ? 'Bildirim kaydedildi ve uygulamadakilere gönderildi'
          : 'Bildirim kayıtlılara eklendi',
    );
  }

  Future<void> _delete() async {
    final existing = widget.existing;
    if (existing == null || _busy) return;
    setState(() => _busy = true);
    final err = await AppScope.read(
      context,
    ).deleteNotificationTemplate(existing.id);
    if (!mounted) return;
    if (err != null) {
      setState(() {
        _busy = false;
        _error = err;
      });
      return;
    }
    Navigator.pop(context, 'Kayıtlı bildirim silindi');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _isEditing ? 'Bildirimi düzenle' : 'Yeni telefon bildirimi',
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                  if (_isEditing)
                    IconButton(
                      tooltip: 'Sil',
                      onPressed: _busy ? null : _delete,
                      icon: Icon(
                        Icons.delete_outline_rounded,
                        color: scheme.error,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _title,
                textCapitalization: TextCapitalization.sentences,
                maxLength: 70,
                validator: (v) =>
                    (v ?? '').trim().isEmpty ? 'Bildirim başlığı gir' : null,
                decoration: const InputDecoration(
                  labelText: 'Bildirim başlığı',
                  hintText: 'Örn. Bugün 2 Kahve Alana 1\'i Bedava!',
                  counterText: '',
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _body,
                textCapitalization: TextCapitalization.sentences,
                maxLines: 3,
                maxLength: 200,
                validator: (v) =>
                    (v ?? '').trim().isEmpty ? 'Bildirim mesajı gir' : null,
                decoration: const InputDecoration(
                  labelText: 'Bildirim mesajı',
                  hintText: 'Örn. Bugüne özel tüm kahvelerde 2 al 1 öde fırsatı!',
                  counterText: '',
                ),
              ),
              const SizedBox(height: 12),
              Container(
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: SwitchListTile(
                  value: _sendNow,
                  onChanged: _busy
                      ? null
                      : (v) => setState(() => _sendNow = v),
                  secondary: Icon(
                    Icons.notifications_active_rounded,
                    color: _sendNow
                        ? scheme.primary
                        : scheme.onSurfaceVariant,
                  ),
                  title: const Text('Uygulamadakilere hemen gönder'),
                  subtitle: const Text(
                    'Kapalıysa sadece kayıtlı bildirimlere kaydedilir',
                  ),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(_error!, style: TextStyle(color: scheme.error)),
              ],
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _busy ? null : _save,
                style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
                icon: _busy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Icon(_sendNow ? Icons.send_rounded : Icons.save_rounded),
                label: Text(
                  _sendNow ? 'Kaydet ve bildirim gönder' : 'Bildirimi kaydet',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Kayıtlı bir bildirimin sağındaki "Gönder" düğmesine basınca açılan
/// telefon bildirimi gönderme ve önizleme ekranı.
class NotificationSendScreen extends StatefulWidget {
  const NotificationSendScreen({super.key, required this.template});
  final SavedNotification template;

  @override
  State<NotificationSendScreen> createState() => _NotificationSendScreenState();
}

class _NotificationSendScreenState extends State<NotificationSendScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _body;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _title = TextEditingController(text: widget.template.title);
    _body = TextEditingController(text: widget.template.body);
  }

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_busy) return;
    if (!(_form.currentState?.validate() ?? false)) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final err = await AppScope.read(context).sendSavedNotification(
      widget.template,
      title: _title.text,
      body: _body.text,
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
    final state = AppScope.of(context);
    final history = state.notifications
        .where((n) => n.campaignId == widget.template.id)
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Telefon bildirimi gönder')),
      body: NarrowPage(
        maxWidth: 560,
        children: [
          Text(
            'Telefonda görünecek bildirim önizlemesi',
            style: theme.textTheme.labelLarge?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: scheme.outlineVariant),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: Brand.ink,
                  child: const Icon(
                    Icons.notifications_active_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _title.text.trim().isEmpty
                            ? 'Bildirim başlığı'
                            : _title.text.trim(),
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _body.text.trim().isEmpty
                            ? 'Bildirim mesajı burada görünecek'
                            : _body.text.trim(),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _title,
                  onChanged: (_) => setState(() {}),
                  maxLength: 70,
                  validator: (v) =>
                      (v ?? '').trim().isEmpty ? 'Bildirim başlığı gir' : null,
                  decoration: const InputDecoration(
                    labelText: 'Bildirim başlığı',
                    counterText: '',
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _body,
                  onChanged: (_) => setState(() {}),
                  maxLines: 3,
                  maxLength: 200,
                  validator: (v) =>
                      (v ?? '').trim().isEmpty ? 'Bildirim mesajı gir' : null,
                  decoration: const InputDecoration(
                    labelText: 'Bildirim mesajı',
                    counterText: '',
                  ),
                ),
              ],
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(_error!, style: TextStyle(color: scheme.error)),
          ],
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: _busy ? null : _send,
            style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
            icon: _busy
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.send_rounded),
            label: const Text('Uygulamadakilere bildirimi gönder'),
          ),
          if (history.isNotEmpty) ...[
            const SizedBox(height: 28),
            Text(
              'Gönderim geçmişi (${history.length})',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 10),
            for (final n in history)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.check_circle_outline_rounded, size: 18),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              n.title,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              n.body,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        formatClock(n.sentAt),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
