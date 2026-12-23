import 'dart:convert';
import 'package:http/http.dart' as http;

/// Gemini REST client. Keep model selection configurable.
class GeminiService {
  GeminiService({http.Client? client, this.model = 'gemini-2.0-flash'})
      : _client = client ?? http.Client();

  final http.Client _client;
  final String model;

  Future<String> generate({
    required String apiKey,
    required String prompt,
  }) async {
    final uri = Uri.https(
      'generativelanguage.googleapis.com',
      '/v1beta/models/$model:generateContent',
      {'key': apiKey},
    );
    final response = await _client
        .post(uri,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'contents': [
                {
                  'role': 'user',
                  'parts': [
                    {'text': prompt}
                  ]
                }
              ],
              'generationConfig': {
                'temperature': 0.35,
                'maxOutputTokens': 2048,
              }
            }))
        .timeout(const Duration(seconds: 45));

    final data = jsonDecode(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message = data is Map<String, dynamic>
          ? data['error']?['message']?.toString()
          : null;
      throw GeminiException(
          message ?? 'Gemini request failed: HTTP ${response.statusCode}');
    }
    if (data is! Map<String, dynamic>) {
      throw const GeminiException('Unexpected Gemini response.');
    }
    final candidates = data['candidates'] as List<dynamic>? ?? [];
    if (candidates.isEmpty) {
      throw const GeminiException('Gemini returned no candidates.');
    }
    final content = candidates.first['content'] as Map<String, dynamic>?;
    final parts = content?['parts'] as List<dynamic>? ?? [];
    final text = parts
        .whereType<Map<String, dynamic>>()
        .map((part) => part['text']?.toString() ?? '')
        .where((part) => part.isNotEmpty)
        .join('\n');
    if (text.isEmpty) {
      throw const GeminiException('Gemini returned an empty response.');
    }
    return text;
  }
}

class GeminiException implements Exception {
  const GeminiException(this.message);
  final String message;
  @override
  String toString() => message;
}
