import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../models/review_model.dart';

class ReviewService {
  Future<Map<String, dynamic>> submitReview({
    required int claimId,
    required int donationId,
    required int reviewerId,
    required int rating,
    required String komentar,
  }) async {
    try {
      final response = await http.post(
        Uri.parse(ApiConfig.submitReview),
        body: {
          'claim_id': claimId.toString(),
          'donation_id': donationId.toString(),
          'reviewer_id': reviewerId.toString(),
          'rating': rating.toString(),
          'komentar': komentar,
        },
      ).timeout(const Duration(seconds: 15));
      return jsonDecode(response.body);
    } catch (e) {
      return {'success': false, 'message': 'Gagal terhubung ke server: $e'};
    }
  }

  Future<StatsModel?> getStats() async {
    try {
      final response = await http
          .get(Uri.parse(ApiConfig.getStats))
          .timeout(const Duration(seconds: 15));
      final data = jsonDecode(response.body);
      if (data['success'] == true) {
        return StatsModel.fromJson(data['stats']);
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  Future<List<Map<String, dynamic>>> getReviews({
    required int userId,
    required String role,
  }) async {
    try {
      final url = Uri.parse(ApiConfig.getReviews).replace(queryParameters: {
        'user_id': userId.toString(),
        'role': role,
      });
      final res = await http.get(url).timeout(const Duration(seconds: 15));
      final decoded = jsonDecode(res.body);
      if (decoded['success'] == true) {
        return List<Map<String, dynamic>>.from(decoded['data'] ?? []);
      }
    } catch (_) {}
    return [];
  }
}
