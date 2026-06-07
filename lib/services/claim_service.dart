import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../models/claim_model.dart';

class ClaimService {
  Future<Map<String, dynamic>> submitClaim({
    required int donationId,
    required int receiverId,
    required String jamJemput,
    required String kendaraan,
    String pesan = '',
  }) async {
    try {
      final response = await http.post(
        Uri.parse(ApiConfig.claimDonation),
        body: {
          'donation_id': donationId.toString(),
          'receiver_id': receiverId.toString(),
          'jam_jemput': jamJemput,
          'kendaraan': kendaraan,
          'pesan': pesan,
        },
      ).timeout(const Duration(seconds: 15));
      return jsonDecode(response.body);
    } catch (e) {
      return {'success': false, 'message': 'Gagal terhubung ke server: $e'};
    }
  }

  Future<List<ClaimModel>> getClaims({
    String donorId = '',
    String receiverId = '',
  }) async {
    try {
      final uri = Uri.parse(ApiConfig.getClaims).replace(queryParameters: {
        if (donorId.isNotEmpty) 'donor_id': donorId,
        if (receiverId.isNotEmpty) 'receiver_id': receiverId,
      });
      final response = await http.get(uri).timeout(const Duration(seconds: 15));
      final data = jsonDecode(response.body);
      if (data['success'] == true) {
        return List<ClaimModel>.from(
          data['data'].map((item) => ClaimModel.fromJson(item)),
        );
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  Future<Map<String, dynamic>> respondClaim({
    required int claimId,
    required String action, // 'approved' or 'rejected'
  }) async {
    try {
      final response = await http.post(
        Uri.parse(ApiConfig.respondClaim),
        body: {'claim_id': claimId.toString(), 'action': action},
      ).timeout(const Duration(seconds: 15));
      return jsonDecode(response.body);
    } catch (e) {
      return {'success': false, 'message': 'Gagal terhubung ke server: $e'};
    }
  }

  Future<Map<String, dynamic>> completeClaim({
    required int claimId,
    required Uint8List fotoBytes,
    required String fotoName,
  }) async {
    try {
      final request = http.MultipartRequest('POST', Uri.parse(ApiConfig.completeClaim));
      request.fields['claim_id'] = claimId.toString();
      request.files.add(http.MultipartFile.fromBytes('foto', fotoBytes, filename: fotoName));
      
      final streamed = await request.send().timeout(const Duration(seconds: 30));
      final res = await http.Response.fromStream(streamed);
      return jsonDecode(res.body);
    } catch (e) {
      return {'success': false, 'message': 'Gagal terhubung ke server: $e'};
    }
  }
}
