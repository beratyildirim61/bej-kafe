import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../state/app_state.dart';
import '../theme.dart';
import 'admin_panel.dart';
import 'profile_screen.dart';

/// Telefon numarasıyla doğrudan giriş (SMS doğrulaması olmadan).
class PhoneLoginScreen extends StatefulWidget {
  const PhoneLoginScreen({super.key, this.admin = false});
  final bool admin;

  @override
  State<PhoneLoginScreen> createState() => _PhoneLoginScreenState();
}

class _PhoneLoginScreenState extends State<PhoneLoginScreen> {
  final _phone = TextEditingController();
  final _phoneForm = GlobalKey<FormState>();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    setState(() => _error = null);
    if (!(_phoneForm.currentState?.validate() ?? true)) return;
    setState(() => _busy = true);
    final err = await AppScope.read(
      context,
    ).signIn(_phone.text, admin: widget.admin);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = err;
    });
    if (err == null) _done();
  }

  void _done() {
    final nav = Navigator.of(context);
    if (widget.admin) {
      nav.pushReplacement(
        MaterialPageRoute<void>(builder: (_) => const AdminPanel()),
      );
    } else {
      nav.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final hint = AppScope.of(context).loginHint;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.admin ? 'Admin girişi' : 'Müşteri girişi'),
      ),
      body: NarrowPage(
        children: [
          Center(
            child: Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: widget.admin ? Brand.ink : Brand.red,
                shape: BoxShape.circle,
              ),
              child: Icon(
                widget.admin
                    ? Icons.admin_panel_settings_rounded
                    : Icons.person_rounded,
                color: Colors.white,
                size: 34,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            widget.admin ? 'Admin girişi' : 'Telefon numaranla giriş yap',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleLarge,
          ),
          const SizedBox(height: 6),
          Text(
            widget.admin
                ? 'Admin paneline erişmek için telefon numaranı gir.'
                : 'Çekirdeklerini ve siparişlerini takip etmek için numaranı gir.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 24),
          Form(
            key: _phoneForm,
            child: TextFormField(
              controller: _phone,
              autofocus: true,
              keyboardType: TextInputType.phone,
              autofillHints: const [AutofillHints.telephoneNumber],
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9+ ()\-]')),
                LengthLimitingTextInputFormatter(20),
              ],
              validator: AppState.validatePhone,
              onFieldSubmitted: (_) => _submit(),
              decoration: const InputDecoration(
                labelText: 'Cep telefonu',
                hintText: '0532 123 45 67',
                prefixIcon: Icon(Icons.phone_rounded),
              ),
            ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Row(
                children: [
                  Icon(
                    Icons.error_outline_rounded,
                    size: 18,
                    color: scheme.error,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(_error!, style: TextStyle(color: scheme.error)),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _busy ? null : _submit,
            style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
            child: _busy
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  )
                : const Text('Giriş yap'),
          ),
          if (hint != null) ...[
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF4D6),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                hint,
                style: theme.textTheme.bodySmall?.copyWith(color: Brand.ink),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
