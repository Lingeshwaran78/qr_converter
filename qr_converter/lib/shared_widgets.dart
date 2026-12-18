import 'package:flutter/material.dart';

class TileCard extends StatelessWidget {
  const TileCard({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: cs.outlineVariant.withAlpha(110)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(12),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: child,
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Text(
          text,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                letterSpacing: 0.3,
              ),
        ),
      );
}

void toast(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(message),
      behavior: SnackBarBehavior.floating,
      width: 260,
    ));
}

enum QrKind {
  text('Text / URL', Icons.text_fields),
  wifi('Wi-Fi', Icons.wifi),
  contact('Contact', Icons.contact_page),
  email('Email', Icons.email),
  phone('Phone', Icons.phone),
  sms('SMS', Icons.sms);

  const QrKind(this.label, this.icon);
  final String label;
  final IconData icon;
}

// ───────────────────────── Theme ─────────────────────────

ThemeData buildTheme(Brightness brightness) {
  final scheme = ColorScheme.fromSeed(
    seedColor: const Color(0xFF5B4BFF),
    brightness: brightness,
  );
  OutlineInputBorder border([Color? color, double width = 1]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: color == null ? BorderSide.none : BorderSide(color: color, width: width),
      );
  final buttonShape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surface,
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surfaceContainerHighest.withAlpha(120),
      border: border(),
      enabledBorder: border(),
      focusedBorder: border(scheme.primary, 1.6),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 48),
        shape: buttonShape,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 48),
        shape: buttonShape,
      ),
    ),
  );
}

class Field {
  const Field(this.key, this.label, {this.lines = 1, this.type, this.required = false});
  final String key;
  final String label;
  final int lines;
  final TextInputType? type;
  final bool required;
}

List<Field> fieldsFor(QrKind k) => switch (k) {
      QrKind.text => const [
          Field('text', 'Text or URL', lines: 3, required: true),
        ],
      QrKind.wifi => const [
          Field('ssid', 'Network name (SSID)', required: true),
          Field('password', 'Password'),
        ],
      QrKind.contact => const [
          Field('first', 'First name', required: true),
          Field('last', 'Last name'),
          Field('org', 'Company'),
          Field('tel', 'Phone', type: TextInputType.phone),
          Field('mail', 'Email', type: TextInputType.emailAddress),
          Field('url', 'Website', type: TextInputType.url),
        ],
      QrKind.email => const [
          Field('to', 'To', required: true, type: TextInputType.emailAddress),
          Field('subject', 'Subject'),
          Field('body', 'Message', lines: 4),
        ],
      QrKind.phone => const [
          Field('num', 'Phone number', required: true, type: TextInputType.phone),
        ],
      QrKind.sms => const [
          Field('num', 'Phone number', required: true, type: TextInputType.phone),
          Field('msg', 'Message', lines: 3),
        ],
    };

/// Escapes characters that are special in the Wi-Fi QR format.
String wifiEsc(String s) => s.replaceAllMapped(RegExp(r'([\\;,:"])'), (m) => '\\${m[1]}');

class PresetTile extends StatelessWidget {
  const PresetTile({
    super.key,
    required this.kind,
    required this.selected,
    required this.onTap,
  });
  final QrKind kind;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: 100,
          height: 76,
          decoration: BoxDecoration(
            color: selected ? cs.primaryContainer : cs.surfaceContainerHighest.withAlpha(90),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? cs.primary : Colors.transparent,
              width: 1.6,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(kind.icon, color: selected ? cs.primary : cs.onSurfaceVariant),
              const SizedBox(height: 6),
              Text(
                kind.label,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? cs.onPrimaryContainer : cs.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
