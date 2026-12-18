import 'package:flutter/material.dart';
// import 'package:qr_converter/ad_slot.dart';
import 'package:qr_converter/generate_tab.dart';
import 'package:qr_converter/scan_tab.dart';
import 'package:qr_converter/shared_widgets.dart';

const _maxContentWidth = 1000.0;

void main() => runApp(const QrApp());

class QrApp extends StatelessWidget {
  const QrApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'QR Studio',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: ThemeMode.system,
      home: const HomeScreen(),
    );
  }
}

// ───────────────────────── Shell ─────────────────────────

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _mode = 0;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [cs.primaryContainer.withAlpha(110), cs.surface],
            stops: const [0, 0.4],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: _maxContentWidth),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const _Header(),
                          const SizedBox(height: 24),
                          Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 380),
                              child: SizedBox(
                                width: double.infinity,
                                child: SegmentedButton<int>(
                                  showSelectedIcon: false,
                                  expandedInsets: EdgeInsets.zero,
                                  segments: const [
                                    ButtonSegment(
                                      value: 0,
                                      icon: Icon(Icons.qr_code_2),
                                      label: Text('Create QR'),
                                    ),
                                    ButtonSegment(
                                      value: 1,
                                      icon: Icon(Icons.image_search),
                                      label: Text('Read QR'),
                                    ),
                                  ],
                                  selected: {_mode},
                                  onSelectionChanged: (s) => setState(() => _mode = s.first),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),
                          // Offstage keeps each tab's state while hidden.
                          Offstage(offstage: _mode != 0, child: const GenerateTab()),
                          Offstage(offstage: _mode != 1, child: const ScanTab()),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              // const AdSlot(), // Phase 2: replace with a real ad widget
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            gradient: LinearGradient(colors: [cs.primary, cs.tertiary]),
          ),
          child: Icon(Icons.qr_code_2, color: cs.onPrimary, size: 28),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('QR Studio', style: tt.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
              Text('Create and read QR codes in seconds', style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant)),
            ],
          ),
        ),
      ],
    );
  }
}
