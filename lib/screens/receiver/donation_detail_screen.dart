import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:http/http.dart' as http;
import 'package:cached_network_image/cached_network_image.dart';
import '../../config/app_colors.dart';
import '../../models/user_model.dart';
import '../../models/donation_model.dart';
import '../../services/claim_service.dart';
import '../../widgets/app_dialogs.dart';

// ── Nominatim geocoding ────────────────────────────────────────────────────
// Falls back to known major-city coords if lookup fails
final Map<String, LatLng> _cityCoords = {
  'medan':     LatLng(3.5952, 98.6722),
  'jakarta':   LatLng(-6.2088, 106.8456),
  'surabaya':  LatLng(-7.2575, 112.7521),
  'bandung':   LatLng(-6.9175, 107.6191),
  'bekasi':    LatLng(-6.2349, 106.9896),
  'depok':     LatLng(-6.4025, 106.7942),
  'tangerang': LatLng(-6.1781, 106.6297),
  'semarang':  LatLng(-6.9667, 110.4167),
  'yogyakarta':LatLng(-7.7956, 110.3695),
  'malang':    LatLng(-7.9778, 112.6294),
  'bogor':     LatLng(-6.5971, 106.8060),
  'makassar':  LatLng(-5.1477, 119.4327),
  'palembang': LatLng(-2.9761, 104.7754),
  'denpasar':  LatLng(-8.6705, 115.2126),
  'pekanbaru': LatLng(0.5333, 101.4500),
};

// Cache so we don't call Nominatim twice for the same address
final Map<String, LatLng> _geocodeCache = {};

Future<LatLng> _geocodeAddress(String address) async {
  if (address.isEmpty) return const LatLng(-6.2088, 106.8456);

  // Return cached result
  if (_geocodeCache.containsKey(address)) return _geocodeCache[address]!;

  final queries = [
    address,
    address.replaceAll(RegExp(r'\b(jl\.?|jalan)\b', caseSensitive: false), '').trim(),
  ];

  for (final q in queries) {
    if (q.isEmpty) continue;
    try {
      final uri = Uri.parse('https://nominatim.openstreetmap.org/search').replace(
        queryParameters: {
          'q': q,
          'format': 'json',
          'limit': '1',
          'countrycodes': 'id',
        },
      );
      final response = await http.get(uri, headers: {'User-Agent': 'MealBridgeApp/1.0'})
          .timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        if (data.isNotEmpty) {
          final lat = double.parse(data[0]['lat'].toString());
          final lon = double.parse(data[0]['lon'].toString());
          final coord = LatLng(lat, lon);
          _geocodeCache[address] = coord;
          return coord;
        }
      }
    } catch (_) {}
  }

  // 2. Fall back to city-name matching
  final lower = address.toLowerCase();
  for (final entry in _cityCoords.entries) {
    if (lower.contains(entry.key)) {
      _geocodeCache[address] = entry.value;
      return entry.value;
    }
  }

  // 3. Deterministic fallback (Medan area default)
  final offset = (address.hashCode % 100) / 1000.0;
  final fallback = LatLng(3.5952 + offset, 98.6722 + offset);
  _geocodeCache[address] = fallback;
  return fallback;
}

// ── Widget ─────────────────────────────────────────────────────────────────
class DonationDetailScreen extends StatefulWidget {
  final DonationModel donation;
  final UserModel user;
  const DonationDetailScreen({super.key, required this.donation, required this.user});

  @override
  State<DonationDetailScreen> createState() => _DonationDetailScreenState();
}

class _DonationDetailScreenState extends State<DonationDetailScreen> {
  bool _loading = false;
  final _pesanCtrl = TextEditingController();
  final _jamCtrl = TextEditingController();
  final _kendaraanCtrl = TextEditingController();
  LatLng? _coords;
  bool _geocoding = true;

  @override
  void initState() {
    super.initState();
    _resolveCoords();
  }

  Future<void> _resolveCoords() async {
    final c = await _geocodeAddress(widget.donation.lokasi);
    if (mounted) setState(() { _coords = c; _geocoding = false; });
  }

  Future<void> _claim() async {
    final formKey = GlobalKey<FormState>();
    _jamCtrl.text = '';
    _kendaraanCtrl.text = '';
    _pesanCtrl.text = '';

    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        backgroundColor: Colors.white,
        title: const Row(children: [
          Icon(Icons.volunteer_activism_outlined, color: AppColors.primary, size: 24),
          SizedBox(width: 10),
          Text('Klaim Donasi', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w800, color: AppColors.textPrimary, fontSize: 18)),
        ]),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Silakan lengkapi rencana penjemputan Anda:', style: TextStyle(fontFamily: 'Poppins', fontSize: 12, color: AppColors.subtitle)),
                const SizedBox(height: 16),
                
                // Jam Jemput
                TextFormField(
                  controller: _jamCtrl,
                  decoration: InputDecoration(
                    labelText: 'Rencana Jam Jemput *',
                    hintText: 'Contoh: 15:30 atau Jam 4 Sore',
                    labelStyle: const TextStyle(fontFamily: 'Poppins', fontSize: 13, color: AppColors.subtitle),
                    hintStyle: const TextStyle(fontSize: 12, color: Colors.black26),
                    prefixIcon: const Icon(Icons.access_time_rounded, color: AppColors.primary, size: 20),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.border)),
                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.primary, width: 1.5)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                  validator: (v) => v == null || v.trim().isEmpty ? 'Jam jemput wajib diisi' : null,
                ),
                const SizedBox(height: 14),

                // Kendaraan
                TextFormField(
                  controller: _kendaraanCtrl,
                  decoration: InputDecoration(
                    labelText: 'Jenis Kendaraan *',
                    hintText: 'Contoh: Motor, Mobil, Jalan Kaki',
                    labelStyle: const TextStyle(fontFamily: 'Poppins', fontSize: 13, color: AppColors.subtitle),
                    hintStyle: const TextStyle(fontSize: 12, color: Colors.black26),
                    prefixIcon: const Icon(Icons.directions_car_rounded, color: AppColors.primary, size: 20),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.border)),
                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.primary, width: 1.5)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                  validator: (v) => v == null || v.trim().isEmpty ? 'Jenis kendaraan wajib diisi' : null,
                ),
                const SizedBox(height: 14),

                // Pesan (Opsional)
                TextFormField(
                  controller: _pesanCtrl,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: 'Pesan Tambahan (Opsional)',
                    hintText: 'Contoh: Makanan akan dibagikan ke panti asuhan...',
                    labelStyle: const TextStyle(fontFamily: 'Poppins', fontSize: 13, color: AppColors.subtitle),
                    hintStyle: const TextStyle(fontSize: 12, color: Colors.black26),
                    prefixIcon: const Icon(Icons.chat_bubble_outline_rounded, color: AppColors.primary, size: 20),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.border)),
                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.primary, width: 1.5)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal', style: TextStyle(fontFamily: 'Poppins', color: AppColors.subtitle, fontWeight: FontWeight.bold)),
          ),
          ElevatedButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(dialogContext, true);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              elevation: 0,
            ),
            child: const Text('Klaim', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );

    if (confirm != true) return;
    setState(() => _loading = true);

    final result = await ClaimService().submitClaim(
      donationId: widget.donation.id,
      receiverId: widget.user.id,
      jamJemput: _jamCtrl.text.trim(),
      kendaraan: _kendaraanCtrl.text.trim(),
      pesan: _pesanCtrl.text.trim(),
    );

    if (!mounted) return;
    setState(() => _loading = false);

    if (result['success'] == true) {
      await showSuccessDialog(context, title: 'Klaim Berhasil!', message: 'Klaim Anda telah dikirim ke donatur. Tunggu konfirmasi dari mereka.', icon: Icons.check_circle_outline_rounded);
      Navigator.pop(context);
    } else {
      showAppSnack(context, message: result['message'] ?? 'Gagal mengajukan klaim', icon: Icons.error_outline, color: AppColors.danger);
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.donation;
    Color skorColor = d.skorKelayakan >= 75 ? AppColors.primary : d.skorKelayakan >= 50 ? AppColors.secondary : AppColors.danger;

    return Scaffold(
      backgroundColor: AppColors.scaffold,
      body: CustomScrollView(slivers: [
        // ── HEADER IMAGE ─────────────────────────────────────
        SliverAppBar(
          expandedHeight: 280,
          pinned: true,
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          flexibleSpace: FlexibleSpaceBar(
            background: d.fotoUrl.isNotEmpty
                ? Stack(fit: StackFit.expand, children: [
                    CachedNetworkImage(
                      imageUrl: d.fotoUrl, fit: BoxFit.cover,
                      placeholder: (c, u) => Container(color: AppColors.primaryPale, child: const Center(child: CircularProgressIndicator(color: AppColors.primary))),
                      errorWidget: (c, u, e) => _defaultHeroImage(d),
                    ),
                    // Dark gradient overlay on photo
                    Container(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.black.withOpacity(0.1), Colors.black.withOpacity(0.45)]))),
                  ])
                : _defaultHeroImage(d),
          ),
        ),

        SliverToBoxAdapter(
          child: Container(
            transform: Matrix4.translationValues(0, -24, 0),
            decoration: const BoxDecoration(
              color: AppColors.scaffold,
              borderRadius: BorderRadius.only(topLeft: Radius.circular(32), topRight: Radius.circular(32)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                // Title & status
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(child: Text(d.namaMakanan, style: const TextStyle(fontFamily: 'Poppins', fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.textPrimary))),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(color: d.statusColor.withOpacity(0.12), borderRadius: BorderRadius.circular(20)),
                    child: Text(d.statusLabel, style: TextStyle(fontFamily: 'Poppins', color: d.statusColor, fontSize: 12, fontWeight: FontWeight.bold)),
                  ),
                ]),
                const SizedBox(height: 10),
                if (d.deskripsi.isNotEmpty)
                  Text(d.deskripsi, style: const TextStyle(fontFamily: 'Poppins', color: AppColors.subtitle, height: 1.6, fontSize: 13)),

                const SizedBox(height: 20),
                const Divider(color: AppColors.border, height: 1),
                const SizedBox(height: 20),

                // Info tiles
                _infoTile(Icons.restaurant_menu_rounded, 'Jumlah Porsi', '${d.jumlahPorsi} Porsi', AppColors.primary),

                // Map section
                const Text('Lokasi Pengambilan', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textPrimary)),
                const SizedBox(height: 10),
                Container(
                  height: 200,
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), border: Border.all(color: AppColors.border), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 10, offset: const Offset(0, 3))]),
                  clipBehavior: Clip.antiAlias,
                  child: _geocoding
                      ? Container(color: AppColors.primaryPale, child: const Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [CircularProgressIndicator(color: AppColors.primary), SizedBox(height: 12), Text('Memuat peta...', style: TextStyle(fontFamily: 'Poppins', fontSize: 12, color: AppColors.subtitle))])))
                      : Stack(children: [
                          FlutterMap(
                            options: MapOptions(
                              initialCenter: _coords!,
                              initialZoom: 15.0,
                              interactionOptions: const InteractionOptions(flags: InteractiveFlag.all),
                            ),
                            children: [
                              TileLayer(urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png', userAgentPackageName: 'com.mealbridge.app'),
                              MarkerLayer(markers: [
                                Marker(
                                  point: _coords!,
                                  width: 50, height: 50,
                                  child: Column(children: [
                                    Container(padding: const EdgeInsets.all(6), decoration: BoxDecoration(color: AppColors.danger, shape: BoxShape.circle, boxShadow: [BoxShadow(color: AppColors.danger.withOpacity(0.4), blurRadius: 8)]), child: const Icon(Icons.restaurant_rounded, color: Colors.white, size: 16)),
                                    const Icon(Icons.arrow_drop_down, color: AppColors.danger, size: 20),
                                  ]),
                                ),
                              ]),
                            ],
                          ),
                          // Address overlay card
                          Positioned(bottom: 10, left: 10, right: 10, child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 8)]),
                            child: Row(children: [
                              Container(padding: const EdgeInsets.all(6), decoration: BoxDecoration(color: AppColors.secondaryPale, borderRadius: BorderRadius.circular(8)), child: const Icon(Icons.location_on_rounded, color: AppColors.secondary, size: 16)),
                              const SizedBox(width: 10),
                              Expanded(child: Text(d.lokasi, style: const TextStyle(fontFamily: 'Poppins', fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textPrimary), maxLines: 2, overflow: TextOverflow.ellipsis)),
                            ]),
                          )),
                        ]),
                ),
                const SizedBox(height: 20),

                _infoTile(Icons.access_time_filled_rounded, 'Batas Konsumsi', d.batasKonsumsi, const Color(0xFFFFB74D)),
                _infoTile(Icons.person_rounded, 'Donatur', d.donorNama, const Color(0xFF9575CD)),
                if (d.donorTelepon.isNotEmpty)
                  _infoTile(Icons.phone_rounded, 'Kontak Donatur', d.donorTelepon, const Color(0xFF4DB6AC)),

                const SizedBox(height: 12),

                // Skor kelayakan
                if (d.skorKelayakan > 0)
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(color: skorColor.withOpacity(0.07), borderRadius: BorderRadius.circular(20), border: Border.all(color: skorColor.withOpacity(0.2))),
                    child: Row(children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: [BoxShadow(color: skorColor.withOpacity(0.2), blurRadius: 10)]),
                        child: Icon(Icons.health_and_safety_rounded, color: skorColor, size: 26),
                      ),
                      const SizedBox(width: 16),
                      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Text('Skor Kelayakan Pangan', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w700, color: AppColors.textPrimary, fontSize: 13)),
                        Text('${d.skorKelayakan}%', style: TextStyle(fontFamily: 'Poppins', color: skorColor, fontSize: 24, fontWeight: FontWeight.w900)),
                      ]),
                    ]),
                  ),

                // Nutrisi
                if (d.kalori > 0) ...[
                  const SizedBox(height: 20),
                  const Text('Informasi Nutrisi', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w800, color: AppColors.textPrimary, fontSize: 15)),
                  const SizedBox(height: 12),
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    _nutrisiChip('${d.kalori}\nkkal', 'Kalori', const Color(0xFFFF8A65)),
                    _nutrisiChip('${d.protein}g', 'Protein', const Color(0xFFBA68C8)),
                    _nutrisiChip('${d.karbohidrat}g', 'Karbo', const Color(0xFF64B5F6)),
                    _nutrisiChip('${d.lemak}g', 'Lemak', const Color(0xFFFFB74D)),
                  ]),
                ],

                const SizedBox(height: 32),

                if (d.status == 'tersedia' && widget.user.role != 'donatur')
                  SizedBox(
                    width: double.infinity,
                    height: 58,
                    child: ElevatedButton(
                      onPressed: _loading ? null : _claim,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                        elevation: 6,
                        shadowColor: AppColors.primary.withOpacity(0.4),
                      ),
                      child: _loading
                          ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3))
                          : const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                              Icon(Icons.volunteer_activism_rounded, size: 22),
                              SizedBox(width: 10),
                              Text('Klaim Donasi Ini', style: TextStyle(fontFamily: 'Poppins', fontSize: 16, fontWeight: FontWeight.bold)),
                            ]),
                    ),
                  ),
                const SizedBox(height: 24),
              ]),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _defaultHeroImage(DonationModel d) {
    return Container(
      decoration: const BoxDecoration(gradient: AppColors.primaryGradient),
      child: Center(child: Icon(_foodIcon(d.namaMakanan), color: Colors.white.withOpacity(0.7), size: 90)),
    );
  }

  Widget _infoTile(IconData icon, String label, String value, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(children: [
        Container(width: 46, height: 46, decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(13)), child: Icon(icon, color: color, size: 22)),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: const TextStyle(fontFamily: 'Poppins', color: AppColors.subtitle, fontSize: 11)),
          Text(value, style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w700, color: AppColors.textPrimary, fontSize: 14)),
        ])),
      ]),
    );
  }

  Widget _nutrisiChip(String value, String label, Color color) {
    return Expanded(child: Container(
      margin: const EdgeInsets.symmetric(horizontal: 3),
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(16), border: Border.all(color: color.withOpacity(0.2))),
      child: Column(children: [
        Text(value, textAlign: TextAlign.center, style: TextStyle(fontFamily: 'Poppins', color: color, fontWeight: FontWeight.w800, fontSize: 13)),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(fontFamily: 'Poppins', color: AppColors.subtitle, fontSize: 10)),
      ]),
    ));
  }

  IconData _foodIcon(String name) {
    final n = name.toLowerCase();
    if (n.contains('nasi') || n.contains('rice')) return Icons.rice_bowl_outlined;
    if (n.contains('roti') || n.contains('bread')) return Icons.breakfast_dining_outlined;
    if (n.contains('ayam') || n.contains('chicken')) return Icons.kebab_dining_outlined;
    if (n.contains('sayur')) return Icons.eco_outlined;
    if (n.contains('buah')) return Icons.local_florist_outlined;
    if (n.contains('kue') || n.contains('cake')) return Icons.cake_outlined;
    if (n.contains('mie')) return Icons.ramen_dining_outlined;
    if (n.contains('soto') || n.contains('sup')) return Icons.soup_kitchen_outlined;
    return Icons.fastfood_outlined;
  }
}
