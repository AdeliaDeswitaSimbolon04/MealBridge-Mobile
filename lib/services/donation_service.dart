import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../models/donation_model.dart';

class DonationService {
  Future<List<DonationModel>> getDonations({
    String status = 'tersedia',
    String donorId = '',
    String search = '',
  }) async {
    try {
      final uri = Uri.parse(ApiConfig.getDonations).replace(queryParameters: {
        if (status.isNotEmpty) 'status': status,
        if (donorId.isNotEmpty) 'donor_id': donorId,
        if (search.isNotEmpty) 'search': search,
      });

      final response =
          await http.get(uri).timeout(const Duration(seconds: 15));
      final data = jsonDecode(response.body);

      if (data['success'] == true) {
        return List<DonationModel>.from(
          data['data'].map((item) => DonationModel.fromJson(item)),
        );
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  Future<Map<String, dynamic>> addDonation({
    required String donorId,
    required String namaMakanan,
    required String deskripsi,
    required int jumlahPorsi,
    required String lokasi,
    required String jamDibuat,
    required String batasKonsumsi,
    int kalori = 0,
    double protein = 0,
    double karbohidrat = 0,
    double lemak = 0,
    int skorKelayakan = 0,
    Uint8List? fotoBytes,
    String? fotoName,
  }) async {
    try {
      final request =
          http.MultipartRequest('POST', Uri.parse(ApiConfig.addDonation));

      request.fields['donor_id']       = donorId;
      request.fields['nama_makanan']   = namaMakanan;
      request.fields['deskripsi']      = deskripsi;
      request.fields['jumlah_porsi']   = jumlahPorsi.toString();
      request.fields['lokasi']         = lokasi;
      request.fields['jam_dibuat']     = jamDibuat;
      request.fields['batas_konsumsi'] = batasKonsumsi;
      request.fields['kalori']         = kalori.toString();
      request.fields['protein']        = protein.toString();
      request.fields['karbohidrat']    = karbohidrat.toString();
      request.fields['lemak']          = lemak.toString();
      request.fields['skor_kelayakan'] = skorKelayakan.toString();

      if (fotoBytes != null) {
        request.files.add(http.MultipartFile.fromBytes('foto', fotoBytes, filename: fotoName ?? 'photo.jpg'));
      }

      final streamed = await request.send().timeout(const Duration(seconds: 30));
      final res      = await http.Response.fromStream(streamed);
      return jsonDecode(res.body);
    } catch (e) {
      return {'success': false, 'message': 'Gagal terhubung ke server: $e'};
    }
  }
}
