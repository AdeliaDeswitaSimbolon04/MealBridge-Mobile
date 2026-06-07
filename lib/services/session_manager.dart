import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';

class SessionManager {
  static const _keyId     = 'user_id';
  static const _keyNama   = 'user_nama';
  static const _keyEmail  = 'user_email';
  static const _keyTelepon = 'user_telepon';
  static const _keyRole   = 'user_role';
  static const _keyAlamat = 'user_alamat';
  static const _keyStatus = 'user_status';
  static const _keyFoto   = 'user_foto';

  static Future<void> saveUser(UserModel user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyId, user.id);
    await prefs.setString(_keyNama, user.nama);
    await prefs.setString(_keyEmail, user.email);
    await prefs.setString(_keyTelepon, user.telepon);
    await prefs.setString(_keyRole, user.role);
    await prefs.setString(_keyAlamat, user.alamat);
    await prefs.setString(_keyStatus, user.statusVerifikasi);
    await prefs.setString(_keyFoto, user.foto);
  }

  static Future<UserModel?> getUser() async {
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getInt(_keyId);
    if (id == null) return null;
    return UserModel(
      id: id,
      nama: prefs.getString(_keyNama) ?? '',
      email: prefs.getString(_keyEmail) ?? '',
      telepon: prefs.getString(_keyTelepon) ?? '',
      role: prefs.getString(_keyRole) ?? '',
      alamat: prefs.getString(_keyAlamat) ?? '',
      statusVerifikasi: prefs.getString(_keyStatus) ?? '',
      foto: prefs.getString(_keyFoto) ?? '',
    );
  }

  static Future<bool> isLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.containsKey(_keyId);
  }

  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }
}
