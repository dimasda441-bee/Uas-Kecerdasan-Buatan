import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config.dart';
import '../models/prediction.dart';

class ApiException implements Exception {
  final String message;
  ApiException(this.message);
  @override
  String toString() => message;
}

/// Klien REST untuk backend Flask.
class ApiService {
  final String baseUrl;
  final http.Client _client;

  ApiService({this.baseUrl = ApiConfig.baseUrl, http.Client? client})
      : _client = client ?? http.Client();

  Future<dynamic> _post(String path, Map<String, dynamic> body) async {
    final uri = Uri.parse('$baseUrl$path');
    late http.Response response;
    try {
      response = await _client
          .post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 60));
    } catch (e) {
      throw ApiException(
        'Tidak dapat terhubung ke server ($baseUrl).\n'
        'Pastikan backend berjalan dan alamat API benar.',
      );
    }

    final data = response.body.isNotEmpty ? jsonDecode(response.body) : {};
    if (response.statusCode >= 400) {
      final msg = (data is Map && data['error'] != null)
          ? data['error'].toString()
          : 'Server error (${response.statusCode})';
      throw ApiException(msg);
    }
    return data;
  }

  Future<PredictionResult> predictClassical(String text) async {
    final data = await _post('/api/predict', {'text': text});
    return PredictionResult.fromJson(Map<String, dynamic>.from(data));
  }

  Future<PredictionResult> predictLlm(String text, String promptType) async {
    final data = await _post('/api/llm', {
      'text': text,
      'prompt_type': promptType,
    });
    return PredictionResult.fromJson(Map<String, dynamic>.from(data));
  }

  Future<List<PredictionResult>> compare(String text) async {
    final data = await _post('/api/compare', {'text': text});
    final results = (data['results'] as List)
        .map((e) => PredictionResult.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    return results;
  }
}
