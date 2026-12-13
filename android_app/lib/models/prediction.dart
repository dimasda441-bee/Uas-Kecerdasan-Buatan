/// Model hasil prediksi dari backend (klasik maupun LLM).
class PredictionResult {
  final String method; // 'classical' | 'llm'
  final String? promptType; // zero_shot | few_shot | cot (untuk LLM)
  final String? label; // positif | netral | negatif
  final double? confidence; // untuk model klasik
  final String? reasoning; // untuk LLM CoT
  final String? cleanText; // hasil preprocessing model klasik
  final Map<String, double>? scores; // probabilitas tiap kelas
  final String? error;

  const PredictionResult({
    required this.method,
    this.promptType,
    this.label,
    this.confidence,
    this.reasoning,
    this.cleanText,
    this.scores,
    this.error,
  });

  factory PredictionResult.fromJson(Map<String, dynamic> json) {
    final rawScores = json['scores'];
    Map<String, double>? scores;
    if (rawScores is Map) {
      scores = rawScores.map(
        (k, v) => MapEntry(k.toString(), (v as num).toDouble()),
      );
    }
    return PredictionResult(
      method: (json['method'] ?? 'classical').toString(),
      promptType: json['prompt_type']?.toString(),
      label: json['label']?.toString(),
      confidence: (json['confidence'] as num?)?.toDouble(),
      reasoning: json['reasoning']?.toString(),
      cleanText: json['clean_text']?.toString(),
      scores: scores,
      error: json['error']?.toString(),
    );
  }

  String get methodLabel {
    if (method == 'classical') return 'Model Klasik (TF-IDF)';
    switch (promptType) {
      case 'zero_shot':
        return 'LLM - Zero-shot';
      case 'few_shot':
        return 'LLM - Few-shot';
      case 'cot':
        return 'LLM - Role + CoT';
      default:
        return 'LLM';
    }
  }
}
