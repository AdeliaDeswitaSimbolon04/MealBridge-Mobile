import 'package:flutter/material.dart';
import '../config/api_config.dart';

class DonationModel {
  final int id;
  final int donorId;
  final String namaMakanan;
  final String deskripsi;
  final int jumlahPorsi;
  final String foto;
  final String lokasi;
  final String jamDibuat;
  final String batasKonsumsi;
  final int kalori;
  final double protein;
  final double karbohidrat;
  final double lemak;
  final int skorKelayakan;
  final String status;
  final String donorNama;
  final String donorTelepon;
  final String createdAt;

  DonationModel({
    required this.id,
    required this.donorId,
    required this.namaMakanan,
    required this.deskripsi,
    required this.jumlahPorsi,
    required this.foto,
    required this.lokasi,
    required this.jamDibuat,
    required this.batasKonsumsi,
    required this.kalori,
    required this.protein,
    required this.karbohidrat,
    required this.lemak,
    required this.skorKelayakan,
    required this.status,
    required this.donorNama,
    required this.donorTelepon,
    required this.createdAt,
  });

  factory DonationModel.fromJson(Map<String, dynamic> json) {
    return DonationModel(
      id: int.tryParse(json['id'].toString()) ?? 0,
      donorId: int.tryParse(json['donor_id'].toString()) ?? 0,
      namaMakanan: json['nama_makanan'] ?? '',
      deskripsi: json['deskripsi'] ?? '',
      jumlahPorsi: int.tryParse(json['jumlah_porsi'].toString()) ?? 0,
      foto: json['foto'] ?? '',
      lokasi: json['lokasi'] ?? '',
      jamDibuat: json['jam_dibuat'] ?? '',
      batasKonsumsi: json['batas_konsumsi'] ?? '',
      kalori: int.tryParse(json['kalori'].toString()) ?? 0,
      protein: double.tryParse(json['protein'].toString()) ?? 0,
      karbohidrat: double.tryParse(json['karbohidrat'].toString()) ?? 0,
      lemak: double.tryParse(json['lemak'].toString()) ?? 0,
      skorKelayakan: int.tryParse(json['skor_kelayakan'].toString()) ?? 0,
      status: json['status'] ?? 'tersedia',
      donorNama: json['donor_nama'] ?? '',
      donorTelepon: json['donor_telepon'] ?? '',
      createdAt: json['created_at'] ?? '',
    );
  }

  String get fotoUrl {
    if (foto.isEmpty) return '';
    if (foto.startsWith('http')) return foto;
    final path = foto.startsWith('/') ? foto.substring(1) : foto;
    return '${ApiConfig.baseUrl}/$path';
  }

  Color get statusColor {
    switch (status) {
      case 'tersedia': return const Color(0xFF4CAF50);
      case 'diproses': return const Color(0xFFFF9800);
      case 'selesai':  return const Color(0xFF2196F3);
      default:         return const Color(0xFF9E9E9E);
    }
  }

  String get statusLabel {
    switch (status) {
      case 'tersedia': return 'Tersedia';
      case 'diproses': return 'Diproses';
      case 'selesai':  return 'Selesai';
      default:         return 'Kadaluarsa';
    }
  }
}
