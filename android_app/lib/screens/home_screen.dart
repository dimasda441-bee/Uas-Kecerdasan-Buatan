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

  static const _examples = <String>[
    'Barang bagus banget, packing rapi, pengiriman cepat. Recommended!',
    'Barang rusak saat sampai, seller tidak membalas chat, sangat kecewa.',
    'Paket sudah diterima, belum dicoba, semoga awet.',
  ];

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
    return Scaffold(
      appBar: AppBar(
        title: const Text('Analisis Sentimen AI'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(20),
          child: Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(
              'Server: ${ApiConfig.baseUrl}',
              style: const TextStyle(fontSize: 11, color: Colors.white70),
            ),
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _controller,
              minLines: 4,
              maxLines: 8,
              textInputAction: TextInputAction.newline,
              decoration: const InputDecoration(
                labelText: 'Teks ulasan (Bahasa Indonesia)',
                hintText: 'Contoh: Barang bagus, pengiriman cepat...',
                border: OutlineInputBorder(),
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: _examples
                  .map(
                    (e) => ActionChip(
                      label: const Text('Contoh', style: TextStyle(fontSize: 12)),
                      onPressed: () => setState(() => _controller.text = e),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _method,
              decoration: const InputDecoration(
                labelText: 'Metode',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.tune),
              ),
              items: _methods.entries
                  .map(
                    (e) => DropdownMenuItem(value: e.key, child: Text(e.value)),
                  )
                  .toList(),
              onChanged: (v) => setState(() => _method = v ?? 'classical'),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _loading ? null : _analyze,
              icon: _loading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.send),
              label: Text(_loading ? 'Menganalisis...' : 'Analisis Sentimen'),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
            const SizedBox(height: 20),
            if (_error != null)
              Card(
                color: Colors.red.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline, color: Colors.red),
                      const SizedBox(width: 8),
                      Expanded(child: Text(_error!)),
                    ],
                  ),
                ),
              ),
            ..._results.map((r) => _ResultCard(result: r)),
          ],
        ),
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  final PredictionResult result;

  const _ResultCard({required this.result});

  Color get _color {
    if (result.error != null) return Colors.red;
    switch (result.label) {
      case 'positif':
        return Colors.green;
      case 'negatif':
        return Colors.red;
      default:
        return Colors.amber.shade800;
    }
  }

  IconData get _icon {
    switch (result.label) {
      case 'positif':
        return Icons.sentiment_very_satisfied;
      case 'negatif':
        return Icons.sentiment_very_dissatisfied;
      default:
        return Icons.sentiment_neutral;
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasError = result.error != null;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.memory, size: 18, color: Colors.grey.shade600),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    result.methodLabel,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            const Divider(height: 18),
            if (hasError)
              Text(
                'Gagal: ${result.error}',
                style: const TextStyle(color: Colors.red),
              )
            else ...[
              Row(
                children: [
                  Icon(_icon, color: _color, size: 32),
                  const SizedBox(width: 10),
                  Text(
                    (result.label ?? '-').toUpperCase(),
                    style: TextStyle(
                      color: _color,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  if (result.confidence != null)
                    Text(
                      '${(result.confidence! * 100).toStringAsFixed(1)}%',
                      style: TextStyle(
                        color: _color,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                ],
              ),
              if (result.confidence != null) ...[
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: result.confidence,
                  color: _color,
                  backgroundColor: _color.withValues(alpha: 0.15),
                ),
              ],
              if (result.scores != null) ...[
                const SizedBox(height: 10),
                ...result.scores!.entries.map(
                  (e) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      children: [
                        SizedBox(width: 70, child: Text(e.key)),
                        Expanded(
                          child: LinearProgressIndicator(
                            value: e.value,
                            color: Colors.blueGrey,
                            backgroundColor: Colors.blueGrey.withValues(alpha: 0.12),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text('${(e.value * 100).toStringAsFixed(1)}%',
                            style: const TextStyle(fontSize: 12)),
                      ],
                    ),
                  ),
                ),
              ],
              if (result.reasoning != null && result.reasoning!.isNotEmpty) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Alasan (LLM):',
                          style: TextStyle(
                              fontSize: 12, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 4),
                      Text(result.reasoning!),
                    ],
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}
