import 'package:flutter/foundation.dart' show kIsWeb;
import '../config/api_config.dart';

class UserModel {
  final int id;
  final String nama;
  final String email;
  final String telepon;
  final String role;
  final String alamat;
  final String statusVerifikasi;
  final String foto;

  UserModel({
    required this.id,
    required this.nama,
    required this.email,
    required this.telepon,
    required this.role,
    required this.alamat,
    required this.statusVerifikasi,
    this.foto = '',
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: int.tryParse(json['id'].toString()) ?? 0,
      nama: json['nama'] ?? '',
      email: json['email'] ?? '',
      telepon: json['telepon'] ?? '',
      role: json['role'] ?? '',
      alamat: json['alamat'] ?? '',
      statusVerifikasi: json['status_verifikasi'] ?? 'pending',
      // Accept either 'foto' (normalized) or 'foto_profil' (raw DB column)
      foto: json['foto'] ?? json['foto_profil'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nama': nama,
      'email': email,
      'telepon': telepon,
      'role': role,
      'alamat': alamat,
      'status_verifikasi': statusVerifikasi,
      'foto': foto,
    };
  }

  String get fotoUrl {
    if (foto.isEmpty) return '';
    if (foto.startsWith('http')) return foto;
    final path = foto.startsWith('/') ? foto.substring(1) : foto;
    return '${ApiConfig.baseUrl}/$path';
  }

  UserModel copyWith({
    String? nama,
    String? email,
    String? telepon,
    String? alamat,
    String? foto,
    String? statusVerifikasi,
  }) {
    return UserModel(
      id: id,
      nama: nama ?? this.nama,
      email: email ?? this.email,
      telepon: telepon ?? this.telepon,
      role: role,
      alamat: alamat ?? this.alamat,
      statusVerifikasi: statusVerifikasi ?? this.statusVerifikasi,
      foto: foto ?? this.foto,
    );
  }
}
