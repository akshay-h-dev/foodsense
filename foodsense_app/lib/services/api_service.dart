import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../constants.dart';
import '../models/nutrition_result.dart';

/// All network calls to the Flask REST API live here.
/// Every method returns a [NutritionResult] on success or throws an
/// [ApiException] with a human-readable message on failure.
class ApiService {
  ApiService._();
  static final ApiService instance = ApiService._();

  // ── POST /predict ──────────────────────────────────────────────────────────

  /// Sends a food image (JPEG/PNG) to the Flask /predict endpoint.
  ///
  /// Uses multipart form-data with the field name `image`.
  /// The backend returns:
  ///   {"food":"biryani","calories":450,"protein":18,"carbs":60,"fat":14}
  Future<NutritionResult> predictFromImage(File imageFile) async {
    try {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse(AppConstants.kPredictEndpoint),
      );

      // Attach the image file under the field name 'image'
      request.files.add(
        await http.MultipartFile.fromPath('image', imageFile.path),
      );

      final streamedResponse = await request.send()
          .timeout(const Duration(seconds: 30));

      final response = await http.Response.fromStream(streamedResponse);
      return _parseNutritionResponse(response, source: 'scan');
    } on SocketException {
      throw ApiException('No internet connection. Check your network.');
    } on TimeoutException {
      throw ApiException('Request timed out. The server may be unavailable.');
    }
  }

  // ── POST /voice ────────────────────────────────────────────────────────────

  /// Sends a text description of a meal to the Flask /voice endpoint.
  ///
  /// Request body: {"text": "two rotis and dal"}
  /// The backend returns the same nutrition JSON as /predict.
  Future<NutritionResult> predictFromText(String text) async {
    try {
      final response = await http.post(
        Uri.parse(AppConstants.kVoiceEndpoint),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'text': text}),
      ).timeout(const Duration(seconds: 30));

      return _parseNutritionResponse(response, source: 'voice');
    } on SocketException {
      throw ApiException('No internet connection. Check your network.');
    } on TimeoutException {
      throw ApiException('Request timed out. The server may be unavailable.');
    }
  }

  // ── Shared response parser ─────────────────────────────────────────────────

  NutritionResult _parseNutritionResponse(
      http.Response response, {required String source}) {
    if (response.statusCode == 200) {
      try {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        if (source == 'voice' && json.containsKey('total')) {
          // Backend /voice returns:
          // {
          //   "transcript":"...",
          //   "items":[{"food":"roti", ...}, ...],
          //   "total":{"calories":305, ...}
          // }
          final total = (json['total'] as Map<String, dynamic>? ?? {});
          final items = (json['items'] as List<dynamic>? ?? []);
          final foodNames = items
              .map((e) {
                final m = e as Map<String, dynamic>;
                return (m['display'] ?? m['food'])?.toString() ?? '';
              })
              .where((s) => s.isNotEmpty)
              .toList();

          final merged = <String, dynamic>{
            'food': foodNames.isEmpty ? 'voice meal' : foodNames.join(' + '),
            'calories': total['calories'] ?? 0,
            'protein': total['protein'] ?? 0,
            'carbs': total['carbs'] ?? 0,
            'fat': total['fat'] ?? 0,
            'fibre': total['fibre'] ?? 0,
            'per': '1 serving',
          };
          return NutritionResult.fromApi(merged, source: source);
        }
        return NutritionResult.fromApi(json, source: source);
      } catch (_) {
        throw ApiException(
            'Invalid response from server. Please try again.');
      }
    } else if (response.statusCode == 404) {
      throw ApiException('Nutrition not found for this food.');
    } else if (response.statusCode == 400) {
      throw ApiException('Could not recognise the food. Please try again.');
    } else if (response.statusCode == 500) {
      throw ApiException('Server error. Please try again later.');
    } else {
      throw ApiException('Unexpected error (${response.statusCode}).');
    }
  }
}

// ── Custom exception ────────────────────────────────────────────────────────

/// Wraps network and parsing errors with a user-readable message.
class ApiException implements Exception {
  final String message;
  const ApiException(this.message);

  @override
  String toString() => 'ApiException: $message';
}