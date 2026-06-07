class ReviewModel {
  final int id;
  final int claimId;
  final int donationId;
  final int reviewerId;
  final int rating;
  final String komentar;
  final String createdAt;

  ReviewModel({
    required this.id,
    required this.claimId,
    required this.donationId,
    required this.reviewerId,
    required this.rating,
    required this.komentar,
    required this.createdAt,
  });

  factory ReviewModel.fromJson(Map<String, dynamic> json) {
    return ReviewModel(
      id: int.tryParse(json['id'].toString()) ?? 0,
      claimId: int.tryParse(json['claim_id'].toString()) ?? 0,
      donationId: int.tryParse(json['donation_id'].toString()) ?? 0,
      reviewerId: int.tryParse(json['reviewer_id'].toString()) ?? 0,
      rating: int.tryParse(json['rating'].toString()) ?? 5,
      komentar: json['komentar'] ?? '',
      createdAt: json['created_at'] ?? '',
    );
  }
}

class StatsModel {
  final int totalDonatur;
  final int totalPenerima;
  final int totalDonasi;
  final int totalPorsiTersalurkan;
  final int porsiTersedia;
  final int donasiAktif;
  final int totalDistribusi;
  final double foodWasteSavedKg;

  StatsModel({
    required this.totalDonatur,
    required this.totalPenerima,
    required this.totalDonasi,
    required this.totalPorsiTersalurkan,
    required this.porsiTersedia,
    required this.donasiAktif,
    required this.totalDistribusi,
    required this.foodWasteSavedKg,
  });

  factory StatsModel.fromJson(Map<String, dynamic> json) {
    return StatsModel(
      totalDonatur: int.tryParse(json['total_donatur'].toString()) ?? 0,
      totalPenerima: int.tryParse(json['total_penerima'].toString()) ?? 0,
      totalDonasi: int.tryParse(json['total_donasi'].toString()) ?? 0,
      totalPorsiTersalurkan: int.tryParse(json['total_porsi_tersalurkan'].toString()) ?? 0,
      porsiTersedia: int.tryParse(json['porsi_tersedia'].toString()) ?? 0,
      donasiAktif: int.tryParse(json['donasi_aktif'].toString()) ?? 0,
      totalDistribusi: int.tryParse(json['total_distribusi'].toString()) ?? 0,
      foodWasteSavedKg: double.tryParse(json['food_waste_saved_kg'].toString()) ?? 0,
    );
  }
}
