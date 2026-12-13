import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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

  /// Pilihan metode sebagai panel kaca yang meluncur dari bawah.
  Future<void> _pickMethod() async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      elevation: 0,
      isScrollControlled: true,
      barrierColor: Colors.black12,
      builder: (context) => SafeArea(
        minimum: const EdgeInsets.all(12),
        child: _Glass(
          radius: 30,
          padding: const EdgeInsets.all(8),
          child: Material(
            // Cukup pekat supaya tombol gelap di belakang tidak mengganggu.
            color: Colors.white.withValues(alpha: 0.75),
            borderRadius: BorderRadius.circular(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final e in _methods.entries)
                  _Lift(
                    child: ListTile(
                      title: Text(e.value),
                      selected: e.key == _method,
                      selectedTileColor: Colors.black.withValues(alpha: 0.07),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(22),
                      ),
                      trailing: e.key == _method
                          ? const Icon(Icons.check)
                          : null,
                      onTap: () => Navigator.pop(context, e.key),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    if (picked != null && mounted) setState(() => _method = picked);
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
            radius: 30,
            padding: const EdgeInsets.all(12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Lift(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: _pickMethod,
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Metode',
                        prefixIcon: Icon(Icons.tune),
                        suffixIcon: Icon(Icons.expand_more),
                      ),
                      child: Text(_methods[_method]!),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                _Lift(
                  child: FilledButton.icon(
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
                ),
              ],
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
                      fontWeight: FontWeight.w700,
                      height: 1.15,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 20),
                  _ReviewInput(
                    controller: _controller,
                    onClear: () => setState(() {
                      _controller.clear();
                      _results = [];
                      _error = null;
                    }),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Coba contoh',
                    style: TextStyle(fontSize: 12, color: scheme.outline),
                  ),
                  const SizedBox(height: 8),
                  ValueListenableBuilder(
                    valueListenable: _controller,
                    builder: (context, value, _) => Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final (i, e) in _examples.entries.indexed) ...[
                          if (i > 0) const SizedBox(width: 8),
                          Expanded(
                            child: _Lift(
                              child: _ExampleCard(
                                label: _capitalize(e.key),
                                icon: _sentimentIcon(e.key),
                                text: e.value,
                                selected: value.text == e.value,
                                onTap: () => setState(() {
                                  _controller.text = e.value;
                                  _results = [];
                                  _error = null;
                                }),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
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
                  // Hasil muncul dengan memudar sambil naik sedikit.
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 450),
                    switchInCurve: Curves.easeOutCubic,
                    transitionBuilder: (child, animation) => FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween(
                          begin: const Offset(0, 0.08),
                          end: Offset.zero,
                        ).animate(animation),
                        child: child,
                      ),
                    ),
                    child: Column(
                      key: ValueKey(_results),
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final r in _results) _ResultCard(result: r),
                      ],
                    ),
                  ),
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

/// Kotak ulasan: terangkat saat fokus, dengan hitung kata, tempel, dan hapus.
class _ReviewInput extends StatefulWidget {
  final TextEditingController controller;
  final VoidCallback onClear;

  const _ReviewInput({required this.controller, required this.onClear});

  @override
  State<_ReviewInput> createState() => _ReviewInputState();
}

class _ReviewInputState extends State<_ReviewInput> {
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text ?? '';
    if (mounted && text.isNotEmpty) widget.controller.text = text;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final focused = _focus.hasFocus;
    return GestureDetector(
      onTap: _focus.requestFocus,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.fromLTRB(18, 16, 8, 4),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: focused ? Colors.black : scheme.outlineVariant,
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: focused ? 0.14 : 0.05),
              blurRadius: focused ? 28 : 12,
              offset: Offset(0, focused ? 10 : 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: widget.controller,
              focusNode: _focus,
              minLines: 3,
              maxLines: 8,
              textInputAction: TextInputAction.newline,
              decoration: const InputDecoration(
                hintText: 'Tulis atau tempel ulasan produk di sini...',
                isDense: true,
                contentPadding: EdgeInsets.only(right: 10),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
              ),
            ),
            ValueListenableBuilder(
              valueListenable: widget.controller,
              builder: (context, value, _) {
                final text = value.text.trim();
                final words = text.isEmpty
                    ? 0
                    : text.split(RegExp(r'\s+')).length;
                return Row(
                  children: [
                    Text(
                      '$words kata',
                      style: TextStyle(fontSize: 12, color: scheme.outline),
                    ),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: _paste,
                      icon: const Icon(Icons.content_paste, size: 16),
                      label: const Text('Tempel'),
                    ),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      transitionBuilder: (child, animation) =>
                          ScaleTransition(scale: animation, child: child),
                      child: text.isEmpty
                          ? const SizedBox(height: 48)
                          : IconButton(
                              tooltip: 'Hapus teks',
                              icon: const Icon(Icons.close, size: 20),
                              onPressed: widget.onClear,
                            ),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Kartu contoh ulasan; menjadi hitam saat teksnya sedang dipakai.
class _ExampleCard extends StatelessWidget {
  final String label;
  final IconData icon;
  final String text;
  final bool selected;
  final VoidCallback onTap;

  const _ExampleCard({
    required this.label,
    required this.icon,
    required this.text,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final foreground = selected ? Colors.white : Colors.black;
    return Semantics(
      selected: selected,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: selected ? Colors.black : Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected ? Colors.black : scheme.outlineVariant,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 22, color: foreground),
              const SizedBox(height: 8),
              Text(
                label,
                style: TextStyle(
                  color: foreground,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                text,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  color: foreground.withValues(alpha: 0.65),
                ),
              ),
            ],
          ),
        ),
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
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        children: [
          for (final (icon, title, detail) in _items)
            _Lift(
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(icon, size: 22),
                title: Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(detail),
              ),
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
    final caption = TextStyle(fontSize: 11, color: scheme.outline);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 30,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  result.methodLabel.toUpperCase(),
                  style: caption.copyWith(letterSpacing: 1.4),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Text(
                  error != null ? 'Gagal' : _capitalize(result.label ?? '-'),
                  style: TextStyle(
                    color: color,
                    fontSize: 38,
                    height: 1,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -1,
                  ),
                ),
              ),
              if (result.confidence != null)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${(result.confidence! * 100).toStringAsFixed(1)}%',
                      style: const TextStyle(
                        fontSize: 26,
                        height: 1,
                        fontWeight: FontWeight.w300,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text('keyakinan', style: caption),
                  ],
                ),
            ],
          ),
          if (error != null)
            Padding(padding: const EdgeInsets.only(top: 14), child: Text(error))
          else ...[
            if (result.scores != null) const SizedBox(height: 18),
            for (final e
                in result.scores?.entries ?? const <MapEntry<String, double>>[])
              _ScoreBar(
                label: _capitalize(e.key),
                value: e.value,
                color: e.key == result.label ? color : scheme.outlineVariant,
              ),
            if (reasoning.isNotEmpty)
              Container(
                margin: const EdgeInsets.only(top: 18),
                padding: const EdgeInsets.only(left: 14),
                decoration: BoxDecoration(
                  border: Border(left: BorderSide(color: color, width: 3)),
                ),
                child: Text(reasoning, style: const TextStyle(height: 1.5)),
              ),
            const SizedBox(height: 14),
            const Divider(height: 1),
            _MethodNote(result),
          ],
        ],
      ),
    );
  }
}

/// Satu baris skor kelas; batangnya mengisi perlahan saat muncul.
class _ScoreBar extends StatelessWidget {
  final String label;
  final double value;
  final Color color;

  const _ScoreBar({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          SizedBox(
            width: 64,
            child: Text(label, style: const TextStyle(fontSize: 13)),
          ),
          Expanded(
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: value),
              duration: const Duration(milliseconds: 800),
              curve: Curves.easeOutCubic,
              builder: (context, v, _) => LinearProgressIndicator(
                value: v,
                minHeight: 6,
                borderRadius: BorderRadius.circular(3),
                color: color,
                backgroundColor: scheme.surfaceContainerHighest.withValues(
                  alpha: 0.5,
                ),
              ),
            ),
          ),
          SizedBox(
            width: 52,
            child: Text(
              '${(value * 100).toStringAsFixed(1)}%',
              textAlign: TextAlign.end,
              style: TextStyle(fontSize: 12, color: scheme.outline),
            ),
          ),
        ],
      ),
    );
  }
}

/// Bayangan abu-abu lembut, supaya efek kaca punya sesuatu untuk dibiaskan.
class _Backdrop extends StatelessWidget {
  const _Backdrop();

  static Widget _blob(double alpha, Alignment center) => DecoratedBox(
    decoration: BoxDecoration(
      gradient: RadialGradient(
        center: center,
        radius: 0.8,
        colors: [
          Colors.black.withValues(alpha: alpha),
          Colors.black.withValues(alpha: 0),
        ],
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
          _blob(0.16, const Alignment(1.1, -0.9)),
          _blob(0.10, const Alignment(-1.2, 0.2)),
          _blob(0.18, const Alignment(0.9, 1)),
        ],
      ),
    );
  }
}

/// Liquid glass: blur latar, kilau diagonal, tepi terang, bayangan luar.
/// Hanya untuk bar yang melayang, bukan kartu konten.
class _Glass extends StatelessWidget {
  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;

  const _Glass({
    required this.child,
    this.radius = 0,
    this.padding = EdgeInsets.zero,
  });

  @override
  Widget build(BuildContext context) {
    // Mode kontras tinggi: buat solid agar tetap terbaca.
    final solid = MediaQuery.highContrastOf(context);
    final borderRadius = BorderRadius.circular(radius);
    Color white(double alpha) =>
        Colors.white.withValues(alpha: solid ? 1 : alpha);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: const [
          BoxShadow(
            color: Color(0x24000000),
            blurRadius: 32,
            offset: Offset(0, 8),
            blurStyle: BlurStyle.outer,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [white(0.75), white(0.3), white(0.55)],
              ),
              borderRadius: borderRadius,
              border: Border.all(color: Colors.white, width: 1.5),
            ),
            child: Padding(padding: padding, child: child),
          ),
        ),
      ),
    );
  }
}

/// Gerak halus: terangkat saat disorot kursor, membal saat ditekan.
class _Lift extends StatefulWidget {
  final Widget child;

  const _Lift({required this.child});

  @override
  State<_Lift> createState() => _LiftState();
}

class _LiftState extends State<_Lift> {
  bool _hover = false;
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: Listener(
        onPointerDown: (_) => setState(() => _down = true),
        onPointerUp: (_) => setState(() => _down = false),
        onPointerCancel: (_) => setState(() => _down = false),
        child: AnimatedScale(
          scale: _down ? 0.95 : (_hover ? 1.03 : 1),
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutBack,
          child: widget.child,
        ),
      ),
    );
  }
}

/// Cara kerja tiap metode, supaya kartu hasilnya bisa dibedakan.
class _MethodNote extends StatelessWidget {
  final PredictionResult result;

  const _MethodNote(this.result);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final small = TextStyle(fontSize: 12, color: scheme.onSurfaceVariant);
    final (icon, title) = switch (result.promptType) {
      'zero_shot' => (Icons.bolt, 'Instruksi saja, tanpa contoh'),
      'few_shot' => (Icons.format_list_numbered, 'Dipandu 3 contoh berlabel'),
      'cot' => (Icons.account_tree_outlined, 'Menalar bertahap'),
      _ => (Icons.functions, 'Menilai dari bobot kata'),
    };
    final details = switch (result.promptType) {
      'few_shot' => [
        for (final e in _HomeScreenState._examples.entries)
          '${_capitalize(e.key)}: "${e.value}"',
      ],
      'cot' => const [
        '1. Cari kata kunci',
        '2. Tentukan memuji, mengeluh, atau netral',
        '3. Beri label akhir',
      ],
      'zero_shot' => const <String>[],
      _ => [
        if (result.cleanText != null)
          'Teks yang dinilai: "${result.cleanText}"',
      ],
    };
    return Material(
      type: MaterialType.transparency,
      child: ExpansionTile(
        dense: true,
        tilePadding: EdgeInsets.zero,
        childrenPadding: const EdgeInsets.only(left: 30, bottom: 4),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        shape: const Border(),
        collapsedShape: const Border(),
        leading: Icon(icon, size: 18),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        // Zero-shot tidak punya rincian, jadi tidak perlu panah.
        enabled: details.isNotEmpty,
        showTrailingIcon: details.isNotEmpty,
        children: [
          for (final detail in details)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(detail, style: small),
            ),
        ],
      ),
    );
  }
}
