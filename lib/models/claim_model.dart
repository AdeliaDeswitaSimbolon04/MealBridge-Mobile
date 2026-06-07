import 'package:flutter/material.dart';

import '../config/api_config.dart';

class ClaimModel {
  final int id;
  final int donationId;
  final int receiverId;
  final String pesan;
  final String status;
  final String createdAt;
  final String jamJemput;
  final String kendaraan;
  final String buktiFoto;
  // From JOIN
  final String namaMakanan;
  final String jumlahPorsi;
  final String lokasi;
  final String foto;
  final String batasKonsumsi;
  final String receiverNama;
  final String receiverTelepon;
  final String donorNama;
  final String donorTelepon;
  final bool isReviewed;
  final int reviewRating;
  final String reviewKomentar;

  ClaimModel({
    required this.id,
    required this.donationId,
    required this.receiverId,
    required this.pesan,
    required this.status,
    required this.createdAt,
    this.jamJemput = '',
    this.kendaraan = '',
    this.buktiFoto = '',
    this.namaMakanan = '',
    this.jumlahPorsi = '',
    this.lokasi = '',
    this.foto = '',
    this.batasKonsumsi = '',
    this.receiverNama = '',
    this.receiverTelepon = '',
    this.donorNama = '',
    this.donorTelepon = '',
    this.isReviewed = false,
    this.reviewRating = 0,
    this.reviewKomentar = '',
  });

  factory ClaimModel.fromJson(Map<String, dynamic> json) {
    return ClaimModel(
      id: int.tryParse(json['id'].toString()) ?? 0,
      donationId: int.tryParse(json['donation_id'].toString()) ?? 0,
      receiverId: int.tryParse(json['receiver_id'].toString()) ?? 0,
      pesan: json['pesan'] ?? '',
      status: json['status'] ?? 'pending',
      createdAt: json['created_at'] ?? '',
      jamJemput: json['jam_jemput'] ?? '',
      kendaraan: json['kendaraan'] ?? '',
      buktiFoto: json['bukti_foto'] ?? '',
      namaMakanan: json['nama_makanan'] ?? '',
      jumlahPorsi: json['jumlah_porsi']?.toString() ?? '',
      lokasi: json['lokasi'] ?? '',
      foto: json['foto'] ?? '',
      batasKonsumsi: json['batas_konsumsi'] ?? '',
      receiverNama: json['receiver_nama'] ?? '',
      receiverTelepon: json['receiver_telepon'] ?? '',
      donorNama: json['donor_nama'] ?? '',
      donorTelepon: json['donor_telepon'] ?? '',
      isReviewed: (int.tryParse(json['is_reviewed'].toString()) ?? 0) == 1,
      reviewRating: int.tryParse(json['review_rating'].toString()) ?? 0,
      reviewKomentar: json['review_komentar'] ?? '',
    );
  }

  String get buktiFotoUrl {
    if (buktiFoto.isEmpty) return '';
    if (buktiFoto.startsWith('http')) return buktiFoto;
    final path = buktiFoto.startsWith('/') ? buktiFoto.substring(1) : buktiFoto;
    return '${ApiConfig.baseUrl}/$path';
  }

  Color get statusColor {
    switch (status) {
      case 'pending':   return const Color(0xFFFF9800);
      case 'approved':  return const Color(0xFF4CAF50);
      case 'rejected':  return const Color(0xFFF44336);
      case 'confirmed': return const Color(0xFF2196F3);
      default:          return const Color(0xFF9E9E9E);
    }
  }

  String get statusLabel {
    switch (status) {
      case 'pending':   return 'Menunggu';
      case 'approved':  return 'Disetujui';
      case 'rejected':  return 'Ditolak';
      case 'confirmed': return 'Selesai';
      default:          return status;
    }
  }
}
