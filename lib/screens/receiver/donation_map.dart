import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:http/http.dart' as http;
import 'package:cached_network_image/cached_network_image.dart';
import '../../config/app_colors.dart';
import '../../models/donation_model.dart';
import '../../services/donation_service.dart';
import '../../models/user_model.dart';
import 'donation_detail_screen.dart';

// ── Geocoding cache ──────────────────────────────────────────────────────────
final Map<String, LatLng> _geocodeCache = {};

const Map<String, LatLng> _cityFallback = {
  'jakarta':    LatLng(-6.2088, 106.8456),
  'surabaya':   LatLng(-7.2575, 112.7521),
  'bandung':    LatLng(-6.9175, 107.6191),
  'medan':      LatLng(3.5952, 98.6722),
  'bekasi':     LatLng(-6.2349, 106.9896),
  'depok':      LatLng(-6.4025, 106.7942),
  'tangerang':  LatLng(-6.1781, 106.6297),
  'semarang':   LatLng(-6.9667, 110.4167),
  'yogyakarta': LatLng(-7.7956, 110.3695),
  'malang':     LatLng(-7.9778, 112.6294),
  'bogor':      LatLng(-6.5971, 106.8060),
  'solo':       LatLng(-7.5666, 110.8316),
  'makassar':   LatLng(-5.1477, 119.4327),
  'palembang':  LatLng(-2.9761, 104.7754),
  'denpasar':   LatLng(-8.6705, 115.2126),
  'pekanbaru':  LatLng(0.5333, 101.4500),
};

Future<LatLng> _geocode(String address) async {
  if (address.isEmpty) return const LatLng(-6.2088, 106.8456);
  if (_geocodeCache.containsKey(address)) return _geocodeCache[address]!;

  final queries = [
    address,
    address.replaceAll(RegExp(r'\b(jl\.?|jalan)\b', caseSensitive: false), '').trim(),
  ];

  for (final q in queries) {
    if (q.isEmpty) continue;
    try {
      final uri = Uri.parse('https://nominatim.openstreetmap.org/search').replace(
        queryParameters: {'q': q, 'format': 'json', 'limit': '1', 'countrycodes': 'id'},
      );
      final res = await http.get(uri, headers: {'User-Agent': 'MealBridgeApp/1.0'})
          .timeout(const Duration(seconds: 8));
      if (res.statusCode == 200) {
        final list = jsonDecode(res.body) as List;
        if (list.isNotEmpty) {
          final c = LatLng(double.parse(list[0]['lat'].toString()), double.parse(list[0]['lon'].toString()));
          _geocodeCache[address] = c;
          return c;
        }
      }
    } catch (_) {}
  }

  // 2. City fallback
  final lower = address.toLowerCase();
  for (final e in _cityFallback.entries) {
    if (lower.contains(e.key)) {
      _geocodeCache[address] = e.value;
      return e.value;
    }
  }

  // 3. Deterministic offset from Jakarta
  final off = (address.hashCode % 100) / 1000.0;
  final fallback = LatLng(-6.2088 + off, 106.8456 + off);
  _geocodeCache[address] = fallback;
  return fallback;
}

// ─────────────────────────────────────────────────────────────────────────────
class DonationMapScreen extends StatefulWidget {
  final UserModel? user;
  const DonationMapScreen({super.key, this.user});

  @override
  State<DonationMapScreen> createState() => _DonationMapScreenState();
}

class _DonationMapScreenState extends State<DonationMapScreen>
    with SingleTickerProviderStateMixin {
  List<DonationModel> _donations = [];
  // Resolved coords for each donation (same index)
  List<LatLng> _coords = [];
  bool _loading = true;
  bool _geocoding = false;
  DonationModel? _selected;
  LatLng? _selectedCoord;
  final MapController _mapCtrl = MapController();

  late AnimationController _panelCtrl;
  late Animation<Offset> _panelSlide;

  @override
  void initState() {
    super.initState();
    _panelCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 350));
    _panelSlide = Tween<Offset>(begin: const Offset(0, 1), end: Offset.zero)
        .animate(CurvedAnimation(parent: _panelCtrl, curve: Curves.easeOutCubic));
    _load();
  }

  @override
  void dispose() {
    _panelCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _selected = null; });
    final data = await DonationService().getDonations(status: 'tersedia');
    if (!mounted) return;
    setState(() { _donations = data; _geocoding = true; _loading = false; });

    // Resolve coords for all donations concurrently
    final futures = data.map((d) => _geocode(d.lokasi)).toList();
    final resolved = await Future.wait(futures);
    if (!mounted) return;
    setState(() { _coords = resolved; _geocoding = false; });

    // Center map on first marker
    if (resolved.isNotEmpty) {
      _mapCtrl.move(resolved.first, 12.0);
    }
  }

  void _select(int index) {
    setState(() {
      _selected = _donations[index];
      _selectedCoord = _coords.length > index ? _coords[index] : null;
    });
    _panelCtrl.forward(from: 0);
    if (_selectedCoord != null) {
      _mapCtrl.move(_selectedCoord!, 15.0);
    }
  }

  void _clearSelection() {
    _panelCtrl.reverse().then((_) {
      if (mounted) setState(() { _selected = null; _selectedCoord = null; });
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffold,
      body: Stack(children: [

        // ── MAP ──────────────────────────────────────────────────
        if (_loading)
          const Center(child: CircularProgressIndicator(color: AppColors.primary))
        else
          FlutterMap(
            mapController: _mapCtrl,
            options: MapOptions(
              initialCenter: _coords.isNotEmpty ? _coords.first : const LatLng(-6.2088, 106.8456),
              initialZoom: 12.0,
              interactionOptions: const InteractionOptions(flags: InteractiveFlag.all),
              onTap: (_, __) => _clearSelection(),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.mealbridge.app',
              ),
              // Markers — only rendered when coords are resolved
              if (!_geocoding)
                MarkerLayer(
                  markers: List.generate(_donations.length, (i) {
                    if (i >= _coords.length) return null;
                    final d = _donations[i];
                    final coord = _coords[i];
                    final isSelected = _selected?.id == d.id;
                    return Marker(
                      point: coord,
                      width: isSelected ? 64 : 50,
                      height: isSelected ? 64 : 50,
                      child: GestureDetector(
                        onTap: () => _select(i),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 250),
                          child: Column(children: [
                            Container(
                              width: isSelected ? 46 : 36,
                              height: isSelected ? 46 : 36,
                              decoration: BoxDecoration(
                                color: isSelected ? AppColors.secondary : AppColors.primary,
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white, width: 2.5),
                                boxShadow: [BoxShadow(
                                  color: (isSelected ? AppColors.secondary : AppColors.primary).withOpacity(0.5),
                                  blurRadius: isSelected ? 16 : 8, offset: const Offset(0, 3),
                                )],
                              ),
                              child: Icon(_foodIcon(d.namaMakanan), color: Colors.white, size: isSelected ? 22 : 18),
                            ),
                            Container(width: 3, height: 6, color: isSelected ? AppColors.secondary : AppColors.primary),
                          ]),
                        ),
                      ),
                    );
                  }).whereType<Marker>().toList(),
                ),
            ],
          ),

        // ── GEOCODING INDICATOR ───────────────────────────────────
        if (_geocoding)
          Positioned(
            top: 80, left: 0, right: 0,
            child: Center(child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 8)]),
              child: const Row(mainAxisSize: MainAxisSize.min, children: [
                SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary)),
                SizedBox(width: 8),
                Text('Memuat lokasi...', style: TextStyle(fontFamily: 'Poppins', fontSize: 12, color: AppColors.subtitle, fontWeight: FontWeight.w600)),
              ]),
            )),
          ),

        // ── OVERLAY APP BAR ───────────────────────────────────────
        Positioned(
          top: 0, left: 0, right: 0,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(children: [
                _floatBtn(Icons.arrow_back_ios_new_rounded, () => Navigator.pop(context)),
                const SizedBox(width: 12),
                Expanded(child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 8)],
                  ),
                  child: Row(children: [
                    const Icon(Icons.restaurant_menu_rounded, color: AppColors.primary, size: 18),
                    const SizedBox(width: 8),
                    Text('${_donations.length} Donasi Tersedia',
                        style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w700, fontSize: 14, color: AppColors.textPrimary)),
                  ]),
                )),
                const SizedBox(width: 12),
                _floatBtn(Icons.refresh_rounded, _load),
              ]),
            ),
          ),
        ),

        // ── ZOOM BUTTONS ──────────────────────────────────────────
        Positioned(
          bottom: _selected != null ? 240 : 110,
          right: 12,
          child: Column(children: [
            _floatBtn(Icons.add_rounded, () => _mapCtrl.move(_mapCtrl.camera.center, _mapCtrl.camera.zoom + 1)),
            const SizedBox(height: 8),
            _floatBtn(Icons.remove_rounded, () => _mapCtrl.move(_mapCtrl.camera.center, _mapCtrl.camera.zoom - 1)),
            const SizedBox(height: 8),
            _floatBtn(Icons.center_focus_strong_outlined, () {
              if (_coords.isNotEmpty) _mapCtrl.move(_coords.first, 12.0);
            }),
          ]),
        ),

        // ── BOTTOM MINI LIST ──────────────────────────────────────
        if (_selected == null && _donations.isNotEmpty)
          Positioned(
            bottom: 0, left: 0, right: 0,
            child: Container(
              height: 100,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(topLeft: Radius.circular(24), topRight: Radius.circular(24)),
                boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10, offset: Offset(0, -2))],
              ),
              child: Column(children: [
                const SizedBox(height: 8),
                Container(width: 36, height: 4, decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(2))),
                const SizedBox(height: 8),
                Expanded(child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: _donations.length,
                  itemBuilder: (_, i) {
                    final d = _donations[i];
                    return GestureDetector(
                      onTap: () => _select(i),
                      child: Container(
                        width: 190,
                        margin: const EdgeInsets.only(right: 10, bottom: 10),
                        decoration: BoxDecoration(
                          color: AppColors.primaryPale,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.primary.withOpacity(0.2)),
                        ),
                        child: Row(children: [
                          // thumbnail
                          ClipRRect(
                            borderRadius: const BorderRadius.horizontal(left: Radius.circular(14)),
                            child: SizedBox(width: 54, height: double.infinity,
                              child: d.fotoUrl.isNotEmpty
                                  ? CachedNetworkImage(imageUrl: d.fotoUrl, fit: BoxFit.cover, errorWidget: (c,u,e) => Container(color: AppColors.primaryPale, child: Icon(_foodIcon(d.namaMakanan), color: AppColors.primary, size: 22)))
                                  : Container(color: AppColors.primaryPale, child: Icon(_foodIcon(d.namaMakanan), color: AppColors.primary, size: 26)),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                              Text(d.namaMakanan, style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w700, fontSize: 11, color: AppColors.textPrimary), maxLines: 1, overflow: TextOverflow.ellipsis),
                              const SizedBox(height: 3),
                              Text('${d.jumlahPorsi} porsi', style: const TextStyle(fontFamily: 'Poppins', fontSize: 10, color: AppColors.primary, fontWeight: FontWeight.w600)),
                            ]),
                          )),
                          const Padding(padding: EdgeInsets.only(right: 8), child: Icon(Icons.chevron_right_rounded, size: 14, color: AppColors.primary)),
                        ]),
                      ),
                    );
                  },
                )),
              ]),
            ),
          ),

        // ── SELECTED DETAIL PANEL ─────────────────────────────────
        if (_selected != null)
          Positioned(
            bottom: 0, left: 0, right: 0,
            child: SlideTransition(
              position: _panelSlide,
              child: Container(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.only(topLeft: Radius.circular(28), topRight: Radius.circular(28)),
                  boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 16, offset: Offset(0, -4))],
                ),
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Container(width: 36, height: 4, decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(2))),
                  const SizedBox(height: 16),
                  Row(children: [
                    // Thumbnail or icon
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: SizedBox(width: 64, height: 64,
                        child: _selected!.fotoUrl.isNotEmpty
                            ? CachedNetworkImage(imageUrl: _selected!.fotoUrl, fit: BoxFit.cover, errorWidget: (c, u, e) => Container(color: AppColors.primaryPale, child: Icon(_foodIcon(_selected!.namaMakanan), color: AppColors.primary, size: 30)))
                            : Container(color: AppColors.primaryPale, child: Icon(_foodIcon(_selected!.namaMakanan), color: AppColors.primary, size: 34)),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(_selected!.namaMakanan, style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w800, fontSize: 16, color: AppColors.textPrimary), maxLines: 1, overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 4),
                      Row(children: [
                        const Icon(Icons.location_on_rounded, size: 14, color: AppColors.primary),
                        const SizedBox(width: 4),
                        Expanded(child: Text(_selected!.lokasi, style: const TextStyle(fontFamily: 'Poppins', fontSize: 11, color: AppColors.subtitle), maxLines: 1, overflow: TextOverflow.ellipsis)),
                      ]),
                      const SizedBox(height: 6),
                      Row(children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(color: AppColors.primaryPale, borderRadius: BorderRadius.circular(10)),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            const Icon(Icons.restaurant_menu_outlined, size: 11, color: AppColors.primary),
                            const SizedBox(width: 4),
                            Text('${_selected!.jumlahPorsi} porsi', style: const TextStyle(fontFamily: 'Poppins', color: AppColors.primary, fontSize: 11, fontWeight: FontWeight.w700)),
                          ]),
                        ),
                        if (_selected!.skorKelayakan > 0) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(color: AppColors.secondaryPale, borderRadius: BorderRadius.circular(10)),
                            child: Row(mainAxisSize: MainAxisSize.min, children: [
                              const Icon(Icons.star_rounded, size: 11, color: AppColors.secondary),
                              const SizedBox(width: 4),
                              Text('${_selected!.skorKelayakan}%', style: const TextStyle(fontFamily: 'Poppins', color: AppColors.secondary, fontSize: 11, fontWeight: FontWeight.w700)),
                            ]),
                          ),
                        ],
                      ]),
                    ])),
                    GestureDetector(onTap: _clearSelection, child: const Icon(Icons.close_rounded, color: AppColors.subtitle, size: 22)),
                  ]),
                  const SizedBox(height: 16),
                  Row(children: [
                    Expanded(child: OutlinedButton(
                      onPressed: _clearSelection,
                      style: OutlinedButton.styleFrom(side: const BorderSide(color: AppColors.border), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), padding: const EdgeInsets.symmetric(vertical: 12)),
                      child: const Text('Tutup', style: TextStyle(fontFamily: 'Poppins', color: AppColors.textSecondary, fontWeight: FontWeight.w600)),
                    )),
                    const SizedBox(width: 12),
                    Expanded(child: ElevatedButton.icon(
                      onPressed: widget.user == null ? null : () => Navigator.push(context, MaterialPageRoute(builder: (_) => DonationDetailScreen(donation: _selected!, user: widget.user!))),
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), padding: const EdgeInsets.symmetric(vertical: 12), elevation: 0),
                      icon: const Icon(Icons.info_outline_rounded, size: 16),
                      label: const Text('Lihat Detail', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w700, fontSize: 13)),
                    )),
                  ]),
                ]),
              ),
            ),
          ),
      ]),
    );
  }

  Widget _floatBtn(IconData icon, VoidCallback onTap) => GestureDetector(
    onTap: onTap,
    child: Container(
      width: 40, height: 40,
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 8)]),
      child: Icon(icon, size: 18, color: AppColors.textPrimary),
    ),
  );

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
