import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../models/user_model.dart';
import 'session_manager.dart';

class AuthService {
  Future<Map<String, dynamic>> login(String email, String password) async {
    try {
      final response = await http.post(
        Uri.parse(ApiConfig.login),
        body: {'email': email, 'password': password},
      ).timeout(const Duration(seconds: 15));

      final data = jsonDecode(response.body);
      if (data['success'] == true) {
        final user = UserModel.fromJson(data['user']);
        await SessionManager.saveUser(user);
      }
      return data;
    } catch (e) {
      return {'success': false, 'message': 'Gagal terhubung ke server: $e'};
    }
  }

  Future<Map<String, dynamic>> register({
    required String nama,
    required String email,
    required String telepon,
    required String password,
    required String role,
    String alamat = '',
  }) async {
    try {
      final response = await http.post(
        Uri.parse(ApiConfig.register),
        body: {
          'nama': nama,
          'email': email,
          'telepon': telepon,
          'password': password,
          'role': role,
          'alamat': alamat,
        },
      ).timeout(const Duration(seconds: 15));

      final data = jsonDecode(response.body);
      if (data['success'] == true && data['user'] != null) {
        final user = UserModel.fromJson(data['user']);
        await SessionManager.saveUser(user);
      }
      return data;
    } catch (e) {
      return {'success': false, 'message': 'Gagal terhubung ke server: $e'};
    }
  }

  Future<Map<String, dynamic>> updateProfile({
    required int userId,
    required String nama,
    required String email,
    required String telepon,
    required String alamat,
    String? password,
    Uint8List? fotoBytes,
    String? fotoName,
  }) async {
    try {
      final request = http.MultipartRequest(
          'POST', Uri.parse(ApiConfig.updateProfile));
      request.fields['user_id'] = userId.toString();
      request.fields['nama']    = nama;
      request.fields['email']   = email;
      request.fields['telepon'] = telepon;
      request.fields['alamat']  = alamat;
      if (password != null && password.isNotEmpty) {
        request.fields['password'] = password;
      }
      if (fotoBytes != null) {
        request.files.add(http.MultipartFile.fromBytes(
            'foto', fotoBytes, filename: fotoName ?? 'avatar.jpg'));
      }
      final streamed = await request.send().timeout(const Duration(seconds: 30));
      final res = await http.Response.fromStream(streamed);
      final data = jsonDecode(res.body);
      if (data['success'] == true && data['user'] != null) {
        final user = UserModel.fromJson(data['user']);
        await SessionManager.saveUser(user);
      }
      return data;
    } catch (e) {
      return {'success': false, 'message': 'Gagal terhubung ke server: $e'};
    }
  }

  Future<List<Map<String, dynamic>>> fetchDonors({String search = ''}) async {
    try {
      final url = Uri.parse(ApiConfig.getDonors).replace(queryParameters: {
        'search': search,
      });
      final res = await http.get(url).timeout(const Duration(seconds: 15));
      final decoded = jsonDecode(res.body);
      if (decoded['success'] == true) {
        return List<Map<String, dynamic>>.from(decoded['data'] ?? []);
      }
    } catch (_) {}
    return [];
  }

  Future<void> logout() async {
    await SessionManager.logout();
  }
}
