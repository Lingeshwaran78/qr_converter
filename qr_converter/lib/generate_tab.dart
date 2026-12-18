import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_converter/shared_widgets.dart';
import 'package:qr_converter/web_download.dart';
import 'package:qr_flutter/qr_flutter.dart';

class GenerateTab extends StatefulWidget {
  const GenerateTab({super.key});

  @override
  State<GenerateTab> createState() => _GenerateTabState();
}

const _qrInk = Color(0xFF14142B);

class _GenerateTabState extends State<GenerateTab> {
  final _controllers = <String, TextEditingController>{};
  QrKind _kind = QrKind.text;
  String _wifiSecurity = 'WPA';
  int _ecc = QrErrorCorrectLevel.M;

  TextEditingController _ctl(QrKind k, String key) =>
      _controllers.putIfAbsent('${k.name}.$key', TextEditingController.new);

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  /// Builds the QR payload for the selected preset.
  /// Throws [FormatException] while required fields are empty.
  String _build() {
    String v(String k) => _ctl(_kind, k).text.trim();

    for (final f in fieldsFor(_kind)) {
      if (f.required && v(f.key).isEmpty) {
        throw FormatException('${f.label} is required.');
      }
    }

    switch (_kind) {
      case QrKind.text:
        return v('text');

      case QrKind.wifi:
        if (_wifiSecurity == 'nopass') {
          return 'WIFI:T:nopass;S:${wifiEsc(v('ssid'))};;';
        }
        return 'WIFI:T:$_wifiSecurity;S:${wifiEsc(v('ssid'))};'
            'P:${wifiEsc(v('password'))};;';

      case QrKind.contact:
        final first = v('first');
        final last = v('last');
        return [
          'BEGIN:VCARD',
          'VERSION:3.0',
          'N:$last;$first;;;',
          'FN:${'$first $last'.trim()}',
          if (v('org').isNotEmpty) 'ORG:${v('org')}',
          if (v('tel').isNotEmpty) 'TEL:${v('tel')}',
          if (v('mail').isNotEmpty) 'EMAIL:${v('mail')}',
          if (v('url').isNotEmpty) 'URL:${v('url')}',
          'END:VCARD',
        ].join('\n');

      case QrKind.email:
        final params = [
          if (v('subject').isNotEmpty) 'subject=${Uri.encodeComponent(v('subject'))}',
          if (v('body').isNotEmpty) 'body=${Uri.encodeComponent(v('body'))}',
        ];
        return 'mailto:${v('to')}${params.isEmpty ? '' : '?${params.join('&')}'}';

      case QrKind.phone:
        return 'tel:${v('num')}';

      case QrKind.sms:
        return 'SMSTO:${v('num')}:${v('msg')}';
    }
  }

  ({String? data, String? message}) _compute() {
    try {
      final data = _build();
      final v = QrValidator.validate(
        data: data,
        version: QrVersions.auto,
        errorCorrectionLevel: _ecc,
      );
      if (!v.isValid) {
        return (
          data: null,
          message: 'Too long for a QR code (${data.length} characters, limit is about 2,900).',
        );
      }
      return (data: data, message: null);
    } on FormatException {
      return (data: null, message: null);
    }
  }

  Future<Uint8List> _renderPng(String data) async {
    const size = 1024.0;
    const pad = 64.0;
    const total = size + pad * 2;
    final painter = QrPainter(
      data: data,
      version: QrVersions.auto,
      errorCorrectionLevel: _ecc,
      gapless: true,
      eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square, color: _qrInk),
      dataModuleStyle: const QrDataModuleStyle(dataModuleShape: QrDataModuleShape.square, color: _qrInk),
    );
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, total, total),
      Paint()..color = Colors.white,
    );
    canvas.translate(pad, pad);
    painter.paint(canvas, const Size(size, size));
    final image = await recorder.endRecording().toImage(total.toInt(), total.toInt());
    final bd = await image.toByteData(format: ui.ImageByteFormat.png);
    return bd!.buffer.asUint8List();
  }

  Widget _formCard() {
    return TileCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionTitle('Type'),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final k in QrKind.values)
                PresetTile(
                  kind: k,
                  selected: _kind == k,
                  onTap: () => setState(() => _kind = k),
                ),
            ],
          ),
          const SizedBox(height: 24),
          const SectionTitle('Details'),
          for (final f in fieldsFor(_kind))
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: TextField(
                controller: _ctl(_kind, f.key),
                onChanged: (_) => setState(() {}),
                keyboardType: f.lines > 1 ? TextInputType.multiline : f.type,
                minLines: f.lines,
                maxLines: f.lines > 1 ? f.lines + 3 : 1,
                decoration: InputDecoration(
                  labelText: f.required ? '${f.label} *' : f.label,
                ),
              ),
            ),
          if (_kind == QrKind.wifi)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: DropdownButtonFormField<String>(
                initialValue: _wifiSecurity,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Security'),
                onChanged: (v) => setState(() => _wifiSecurity = v!),
                items: const [
                  DropdownMenuItem(value: 'WPA', child: Text('WPA / WPA2 / WPA3')),
                  DropdownMenuItem(value: 'WEP', child: Text('WEP')),
                  DropdownMenuItem(value: 'nopass', child: Text('None (open network)')),
                ],
              ),
            ),
          const SizedBox(height: 12),
          const SectionTitle('Reliability'),
          DropdownButtonFormField<int>(
            initialValue: _ecc,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Scan reliability',
              helperText: 'Higher = still scans when scratched or smudged, but the code looks busier.',
              helperMaxLines: 2,
            ),
            onChanged: (v) => setState(() => _ecc = v!),
            items: const [
              DropdownMenuItem(value: QrErrorCorrectLevel.L, child: Text('Basic – clean screens')),
              DropdownMenuItem(value: QrErrorCorrectLevel.M, child: Text('Good – everyday use')),
              DropdownMenuItem(value: QrErrorCorrectLevel.Q, child: Text('Strong – printed codes')),
              DropdownMenuItem(value: QrErrorCorrectLevel.H, child: Text('Maximum – stickers, rough use')),
            ],
          ),
        ],
      ),
    );
  }

  Widget _previewCard(({String? data, String? message}) result) {
    final data = result.data;
    return TileCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionTitle('Preview'),
          Center(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: data != null
                  ? _QrBox(key: ValueKey('$data/$_ecc'), data: data, ecc: _ecc)
                  : _QrPlaceholder(key: const ValueKey('placeholder'), message: result.message),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: data == null
                      ? null
                      : () async => downloadBytes(await _renderPng(data), 'qr_code.png', 'image/png'),
                  icon: const Icon(Icons.download),
                  label: const Text('Download PNG'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: data == null
                      ? null
                      : () async {
                          await Clipboard.setData(ClipboardData(text: data));
                          if (!mounted) return;
                          toast(context, 'Copied');
                        },
                  icon: const Icon(Icons.copy),
                  label: const Text('Copy text'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final form = _formCard();
    final preview = _previewCard(_compute());
    return LayoutBuilder(builder: (context, c) {
      if (c.maxWidth >= 860) {
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 6, child: form),
            const SizedBox(width: 24),
            Expanded(flex: 5, child: preview),
          ],
        );
      }
      return Column(children: [form, const SizedBox(height: 20), preview]);
    });
  }
}

class _QrBox extends StatelessWidget {
  const _QrBox({super.key, required this.data, required this.ecc});
  final String data;
  final int ecc;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE6E6F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(20),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: QrImageView(
        data: data,
        version: QrVersions.auto,
        errorCorrectionLevel: ecc,
        size: 232,
        padding: EdgeInsets.zero,
        backgroundColor: Colors.white,
        eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square, color: _qrInk),
        dataModuleStyle: const QrDataModuleStyle(dataModuleShape: QrDataModuleShape.square, color: _qrInk),
      ),
    );
  }
}

class _QrPlaceholder extends StatelessWidget {
  const _QrPlaceholder({super.key, this.message});
  final String? message;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isError = message != null;
    final color = isError ? cs.error : cs.primary;
    return Container(
      width: 264,
      height: 264,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: (isError ? cs.errorContainer : cs.primaryContainer).withAlpha(70),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(isError ? Icons.error_outline : Icons.qr_code_2, size: 56, color: color.withAlpha(180)),
          const SizedBox(height: 12),
          Text(
            message ?? 'Fill in the details and your QR code appears here.',
            textAlign: TextAlign.center,
            style: TextStyle(color: cs.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
