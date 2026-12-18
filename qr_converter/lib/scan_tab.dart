import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_converter/qr_decoder.dart';
import 'package:qr_converter/shared_widgets.dart';
import 'package:qr_converter/web_download.dart';

class ScanTab extends StatefulWidget {
  const ScanTab({super.key});

  @override
  State<ScanTab> createState() => _ScanTabState();
}

class _ScanTabState extends State<ScanTab> {
  String? _text;
  String? _error;
  bool _busy = false;

  static ({String label, IconData icon}) _typeInfo(String s) {
    final l = s.toLowerCase();
    if (l.startsWith('wifi:')) return (label: 'Wi-Fi network', icon: Icons.wifi);
    if (l.startsWith('begin:vcard')) {
      return (label: 'Contact card', icon: Icons.contact_page);
    }
    if (l.startsWith('mailto:')) return (label: 'Email', icon: Icons.email);
    if (l.startsWith('tel:')) return (label: 'Phone number', icon: Icons.phone);
    if (l.startsWith('smsto:') || l.startsWith('sms:')) {
      return (label: 'SMS', icon: Icons.sms);
    }
    if (_isLink(s)) return (label: 'Link', icon: Icons.link);
    return (label: 'Text', icon: Icons.text_fields);
  }

  static bool _isLink(String s) {
    final uri = Uri.tryParse(s.trim());
    return uri != null && (uri.scheme == 'http' || uri.scheme == 'https') && uri.host.isNotEmpty;
  }

  Future<void> _pick() async {
    final r = await FilePicker.platform.pickFiles(type: FileType.image, withData: true);
    if (r == null || r.files.isEmpty || r.files.first.bytes == null) return;

    setState(() {
      _busy = true;
      _error = null;
      _text = null;
    });
    // Let the spinner paint before the (synchronous) decode.
    await Future<void>.delayed(const Duration(milliseconds: 50));

    try {
      final result = decodeQrFromImage(r.files.first.bytes!);
      if (mounted) setState(() => _text = result);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'No QR code found. Try a sharper, well-lit, cropped image.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: Column(
          children: [
            _UploadZone(busy: _busy, onTap: _pick),
            if (_error != null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: cs.errorContainer.withAlpha(120),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Icon(Icons.error_outline, color: cs.error),
                    const SizedBox(width: 12),
                    Expanded(child: Text(_error!)),
                  ],
                ),
              ),
            ],
            if (_text != null) ...[
              const SizedBox(height: 16),
              _resultCard(context, _text!),
            ],
          ],
        ),
      ),
    );
  }

  Widget _resultCard(BuildContext context, String text) {
    final cs = Theme.of(context).colorScheme;
    final info = _typeInfo(text);
    return TileCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: cs.primaryContainer,
              borderRadius: BorderRadius.circular(99),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(info.icon, size: 16, color: cs.onPrimaryContainer),
                const SizedBox(width: 6),
                Text(
                  info.label,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: cs.onPrimaryContainer,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: cs.surfaceContainerHighest.withAlpha(90),
              borderRadius: BorderRadius.circular(14),
            ),
            child: SelectableText(text),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: text));
                  if (!context.mounted) return;
                  toast(context, 'Copied');
                },
                icon: const Icon(Icons.copy),
                label: const Text('Copy'),
              ),
              if (_isLink(text))
                OutlinedButton.icon(
                  onPressed: () => openUrl(text.trim()),
                  icon: const Icon(Icons.open_in_new),
                  label: const Text('Open link'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _UploadZone extends StatelessWidget {
  const _UploadZone({required this.busy, required this.onTap});
  final bool busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: busy ? null : onTap,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 44, horizontal: 20),
          decoration: BoxDecoration(
            color: cs.primaryContainer.withAlpha(70),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: cs.primary.withAlpha(120), width: 1.5),
          ),
          child: Column(
            children: [
              CircleAvatar(
                radius: 30,
                backgroundColor: cs.primary,
                child: busy
                    ? SizedBox(
                        width: 26,
                        height: 26,
                        child: CircularProgressIndicator(
                          strokeWidth: 3,
                          color: cs.onPrimary,
                        ),
                      )
                    : Icon(Icons.upload_file, color: cs.onPrimary, size: 30),
              ),
              const SizedBox(height: 16),
              Text(
                busy ? 'Reading…' : 'Upload a QR image',
                style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(
                'PNG, JPG or WebP. Screenshots work too.',
                style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
