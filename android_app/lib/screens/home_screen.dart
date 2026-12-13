import 'dart:ui';

import 'package:flutter/material.dart';

import '../config.dart';
import '../models/prediction.dart';
import '../services/api_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _controller = TextEditingController();
  final _api = ApiService();

  static const _methods = <String, String>{
    'classical': 'Model Klasik (TF-IDF)',
    'zero_shot': 'LLM - Zero-shot',
    'few_shot': 'LLM - Few-shot',
    'cot': 'LLM - Role + CoT',
    'compare': 'Bandingkan Semua Metode',
  };

  static const _examples = <String, String>{
    'positif':
        'Barang bagus banget, packing rapi, pengiriman cepat. Recommended!',
    'negatif':
        'Barang rusak saat sampai, seller tidak membalas chat, sangat kecewa.',
    'netral': 'Paket sudah diterima, belum dicoba, semoga awet.',
  };

  String _method = 'classical';
  bool _loading = false;
  String? _error;
  List<PredictionResult> _results = [];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _analyze() async {
    final text = _controller.text.trim();
    if (text.isEmpty) {
      setState(() => _error = 'Masukkan teks ulasan terlebih dahulu.');
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
      _results = [];
    });

    try {
      if (_method == 'compare') {
        final results = await _api.compare(text);
        setState(() => _results = results);
      } else if (_method == 'classical') {
        final r = await _api.predictClassical(text);
        setState(() => _results = [r]);
      } else {
        final r = await _api.predictLlm(text, _method);
        setState(() => _results = [r]);
      }
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } catch (e) {
      setState(() => _error = 'Terjadi kesalahan: $e');
    } finally {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      // Konten mengalir di bawah bar kaca supaya blur-nya kelihatan.
      extendBody: true,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Analisis Sentimen AI'),
        backgroundColor: Colors.transparent,
        scrolledUnderElevation: 0,
        flexibleSpace: const _Glass(child: SizedBox.expand()),
      ),
      // Bar bawah tidak otomatis naik saat keyboard muncul.
      bottomNavigationBar: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SafeArea(
          minimum: const EdgeInsets.all(12),
          child: _Glass(
            radius: 28,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: _method,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Metode',
                      prefixIcon: Icon(Icons.tune),
                    ),
                    items: _methods.entries
                        .map(
                          (e) => DropdownMenuItem(
                            value: e.key,
                            child: Text(e.value),
                          ),
                        )
                        .toList(),
                    onChanged: (v) =>
                        setState(() => _method = v ?? 'classical'),
                  ),
                  const SizedBox(height: 10),
                  FilledButton.icon(
                    onPressed: _loading ? null : _analyze,
                    icon: _loading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.auto_awesome),
                    label: Text(
                      _loading ? 'Menganalisis...' : 'Analisis Sentimen',
                    ),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          const _Backdrop(),
          Builder(
            builder: (context) => SingleChildScrollView(
              // Padding dari Scaffold = tinggi bar atas dan bawah.
              padding:
                  MediaQuery.paddingOf(context) +
                  const EdgeInsets.fromLTRB(20, 20, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Apa kata pembeli tentang produkmu?',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      height: 1.15,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    controller: _controller,
                    minLines: 4,
                    maxLines: 8,
                    textInputAction: TextInputAction.newline,
                    decoration: InputDecoration(
                      hintText: 'Tulis atau tempel ulasan produk di sini...',
                      suffixIcon: IconButton(
                        tooltip: 'Hapus teks',
                        icon: const Icon(Icons.close),
                        onPressed: () => setState(() {
                          _controller.clear();
                          _results = [];
                          _error = null;
                        }),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text('Coba:', style: TextStyle(color: scheme.outline)),
                      for (final e in _examples.entries)
                        ActionChip(
                          avatar: Icon(
                            _sentimentIcon(e.key),
                            size: 18,
                            color: _sentimentColor(e.key),
                          ),
                          label: Text(_capitalize(e.key)),
                          onPressed: () =>
                              setState(() => _controller.text = e.value),
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  if (_error != null)
                    Card.filled(
                      color: scheme.errorContainer,
                      child: ListTile(
                        leading: Icon(Icons.error_outline, color: scheme.error),
                        title: Text(_error!),
                      ),
                    ),
                  ..._results.map((r) => _ResultCard(result: r)),
                  if (_results.isEmpty && _error == null && !_loading)
                    const _Intro(),
                  const SizedBox(height: 8),
                  Text(
                    'Server: ${ApiConfig.baseUrl}',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 11, color: scheme.outline),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Latar diam dengan bercak warna, supaya efek kaca kelihatan.
class _Backdrop extends StatelessWidget {
  const _Backdrop();

  static Widget _blob(Color color, Alignment center) => DecoratedBox(
    decoration: BoxDecoration(
      gradient: RadialGradient(
        center: center,
        radius: 0.9,
        colors: [color.withValues(alpha: 0.45), color.withValues(alpha: 0)],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Theme.of(context).colorScheme.surface,
      child: Stack(
        fit: StackFit.expand,
        children: [
          _blob(const Color(0xFF8B7CFF), Alignment.topRight),
          _blob(const Color(0xFFFF8FC0), Alignment.bottomLeft),
          _blob(const Color(0xFF5FD4E8), const Alignment(1.2, 0.75)),
        ],
      ),
    );
  }
}

/// Isi layar sebelum ada hasil analisis.
class _Intro extends StatelessWidget {
  const _Intro();

  static const _items = [
    (Icons.label_outline, 'Label', 'Positif, netral, atau negatif'),
    (Icons.speed, 'Keyakinan', 'Persentase tiap kelas dari model klasik'),
    (Icons.chat_bubble_outline, 'Alasan', 'Penjelasan LLM, mode Role + CoT'),
  ];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        children: [
          for (final (icon, title, detail) in _items)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                backgroundColor: scheme.primaryContainer,
                foregroundColor: scheme.onPrimaryContainer,
                child: Icon(icon, size: 20),
              ),
              title: Text(
                title,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(detail),
            ),
        ],
      ),
    );
  }
}

String _capitalize(String s) =>
    s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

Color _sentimentColor(String? label) => switch (label) {
  'positif' => Colors.green.shade700,
  'negatif' => Colors.red.shade700,
  _ => Colors.amber.shade800,
};

IconData _sentimentIcon(String? label) => switch (label) {
  'positif' => Icons.sentiment_very_satisfied,
  'negatif' => Icons.sentiment_very_dissatisfied,
  _ => Icons.sentiment_neutral,
};

class _ResultCard extends StatelessWidget {
  final PredictionResult result;

  const _ResultCard({required this.result});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final error = result.error;
    final color = error != null ? scheme.error : _sentimentColor(result.label);
    final reasoning = result.reasoning ?? '';

    return Card.outlined(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: color.withValues(alpha: 0.1),
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Icon(
                  error != null
                      ? Icons.error_outline
                      : _sentimentIcon(result.label),
                  color: color,
                  size: 40,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        result.methodLabel,
                        style: TextStyle(fontSize: 12, color: scheme.outline),
                      ),
                      Text(
                        error != null
                            ? 'Gagal'
                            : _capitalize(result.label ?? '-'),
                        style: TextStyle(
                          color: color,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                if (result.confidence != null)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${(result.confidence! * 100).toStringAsFixed(1)}%',
                        style: TextStyle(
                          color: color,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'keyakinan',
                        style: TextStyle(fontSize: 12, color: scheme.outline),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          if (error != null || result.scores != null || reasoning.isNotEmpty)
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (error != null) Text(error),
                  for (final e
                      in result.scores?.entries ??
                          const <MapEntry<String, double>>[])
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          SizedBox(width: 64, child: Text(_capitalize(e.key))),
                          Expanded(
                            child: LinearProgressIndicator(
                              value: e.value,
                              minHeight: 8,
                              borderRadius: BorderRadius.circular(4),
                              color: _sentimentColor(e.key),
                              backgroundColor: scheme.surfaceContainerHighest,
                            ),
                          ),
                          SizedBox(
                            width: 52,
                            child: Text(
                              '${(e.value * 100).toStringAsFixed(1)}%',
                              textAlign: TextAlign.end,
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (reasoning.isNotEmpty) ...[
                    Text(
                      'Alasan (LLM)',
                      style: TextStyle(fontSize: 12, color: scheme.outline),
                    ),
                    const SizedBox(height: 4),
                    Text(reasoning),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Tiruan "liquid glass": blur latar, lapisan putih tipis, dan tepi terang.
/// Hanya untuk bar dan kontrol yang melayang, bukan kartu konten.
class _Glass extends StatelessWidget {
  final Widget child;
  final double radius;

  const _Glass({required this.child, this.radius = 0});

  @override
  Widget build(BuildContext context) {
    // Mode kontras tinggi: buat solid agar tetap terbaca.
    final solid = MediaQuery.highContrastOf(context);
    final borderRadius = BorderRadius.circular(radius);
    return ClipRRect(
      borderRadius: borderRadius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: solid ? 1 : 0.4),
            borderRadius: borderRadius,
            border: Border.all(color: Colors.white, width: 1.5),
            boxShadow: const [
              BoxShadow(color: Color(0x14000000), blurRadius: 24),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}
