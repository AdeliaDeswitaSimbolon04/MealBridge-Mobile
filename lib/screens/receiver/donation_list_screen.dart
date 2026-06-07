import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../config/app_colors.dart';
import '../../models/user_model.dart';
import '../../models/donation_model.dart';
import '../../services/donation_service.dart';
import 'donation_detail_screen.dart';
import 'donation_map.dart';

class DonationListScreen extends StatefulWidget {
  final UserModel user;
  const DonationListScreen({super.key, required this.user});

  @override
  State<DonationListScreen> createState() => _DonationListScreenState();
}

class _DonationListScreenState extends State<DonationListScreen>
    with SingleTickerProviderStateMixin {
  List<DonationModel> _donations = [];
  bool _loading = true;
  final _searchCtrl = TextEditingController();

  late AnimationController _animCtrl;
  late Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 500));
    _fade = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
    _load();
  }

  @override
  void dispose() { _animCtrl.dispose(); super.dispose(); }

  Future<void> _load({String search = ''}) async {
    setState(() => _loading = true);
    final data = await DonationService().getDonations(status: 'tersedia', search: search);
    if (mounted) {
      setState(() { _donations = data; _loading = false; });
      _animCtrl.forward(from: 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffold,
      appBar: AppBar(
        title: const Text('Donasi Tersedia', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w800)),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: TextButton.icon(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DonationMapScreen(user: widget.user))),
              icon: const Icon(Icons.map_outlined, color: Colors.white, size: 18),
              label: const Text('Peta', style: TextStyle(fontFamily: 'Poppins', color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13)),
            ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: TextField(
              controller: _searchCtrl,
              onSubmitted: (v) => _load(search: v),
              style: const TextStyle(fontFamily: 'Poppins', fontSize: 13),
              decoration: InputDecoration(
                hintText: 'Cari nama makanan atau lokasi...',
                hintStyle: const TextStyle(fontFamily: 'Poppins', fontSize: 13, color: AppColors.subtitle),
                filled: true,
                fillColor: Colors.white,
                prefixIcon: const Icon(Icons.search_rounded, color: AppColors.subtitle),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.clear_rounded, color: AppColors.subtitle),
                  onPressed: () { _searchCtrl.clear(); _load(); },
                ),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
              ),
            ),
          ),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : _donations.isEmpty
              ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Container(padding: const EdgeInsets.all(20), decoration: const BoxDecoration(color: AppColors.primaryPale, shape: BoxShape.circle), child: const Icon(Icons.restaurant_menu_outlined, size: 48, color: AppColors.primary)),
                  const SizedBox(height: 16),
                  const Text('Tidak ada donasi tersedia', style: TextStyle(fontFamily: 'Poppins', color: AppColors.textPrimary, fontSize: 15, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: () => _load(),
                    icon: const Icon(Icons.refresh_rounded, size: 16),
                    label: const Text('Refresh', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600)),
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                  ),
                ]))
              : FadeTransition(
                  opacity: _fade,
                  child: RefreshIndicator(
                    onRefresh: _load,
                    color: AppColors.primary,
                    child: ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _donations.length + 1,
                      itemBuilder: (_, i) {
                        if (i == 0) return _mapBanner();
                        return _card(_donations[i - 1]);
                      },
                    ),
                  ),
                ),
    );
  }

  Widget _mapBanner() {
    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DonationMapScreen(user: widget.user))),
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        height: 90,
        decoration: BoxDecoration(
          gradient: AppColors.primaryGradient,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [BoxShadow(color: AppColors.primary.withOpacity(0.3), blurRadius: 14, offset: const Offset(0, 6))],
        ),
        child: Row(children: [
          const SizedBox(width: 16),
          Container(
            width: 50, height: 50,
            decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(14)),
            child: const Icon(Icons.map_outlined, color: Colors.white, size: 26),
          ),
          const SizedBox(width: 14),
          const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
            Text('Lihat Peta Interaktif', style: TextStyle(fontFamily: 'Poppins', color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14)),
            SizedBox(height: 3),
            Text('Temukan donasi terdekat di sekitar Anda', style: TextStyle(fontFamily: 'Poppins', color: Colors.white70, fontSize: 11)),
          ])),
          const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white70, size: 14),
          const SizedBox(width: 16),
        ]),
      ),
    );
  }

  Widget _card(DonationModel d) {
    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(
          builder: (_) => DonationDetailScreen(donation: d, user: widget.user))),
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.border),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 3))],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // Image / icon area
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            child: d.fotoUrl.isNotEmpty
                ? Stack(
                    children: [
                      CachedNetworkImage(
                        imageUrl: d.fotoUrl,
                        height: 140, width: double.infinity, fit: BoxFit.cover,
                        placeholder: (c, u) => Container(height: 140, color: AppColors.primaryPale, child: const Center(child: CircularProgressIndicator(color: AppColors.primary, strokeWidth: 2))),
                        errorWidget: (c, u, e) => Container(height: 140, color: AppColors.primaryPale, child: Icon(_foodIcon(d.namaMakanan), color: AppColors.primary, size: 52)),
                      ),
                      // Score badge overlay on photo
                      if (d.skorKelayakan > 0)
                        Positioned(top: 10, right: 10, child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: _skorColor(d.skorKelayakan),
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 6)],
                          ),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            const Icon(Icons.star_rounded, color: Colors.white, size: 12),
                            const SizedBox(width: 4),
                            Text('${d.skorKelayakan}%', style: const TextStyle(fontFamily: 'Poppins', color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                          ]),
                        )),
                    ],
                  )
                : Stack(children: [
                    Container(height: 140, color: AppColors.primaryPale, child: Center(child: Icon(_foodIcon(d.namaMakanan), color: AppColors.primary, size: 56))),
                    if (d.skorKelayakan > 0)
                      Positioned(top: 10, right: 10, child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(color: _skorColor(d.skorKelayakan), borderRadius: BorderRadius.circular(20)),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          const Icon(Icons.star_rounded, color: Colors.white, size: 12),
                          const SizedBox(width: 4),
                          Text('${d.skorKelayakan}%', style: const TextStyle(fontFamily: 'Poppins', color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                        ]),
                      )),
                  ]),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(d.namaMakanan, style: const TextStyle(fontFamily: 'Poppins', fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
              const SizedBox(height: 8),
              Row(children: [
                const Icon(Icons.restaurant_menu_outlined, size: 13, color: AppColors.subtitle),
                const SizedBox(width: 4),
                Text('${d.jumlahPorsi} porsi', style: const TextStyle(fontFamily: 'Poppins', color: AppColors.subtitle, fontSize: 12)),
                const SizedBox(width: 14),
                const Icon(Icons.location_on_outlined, size: 13, color: AppColors.subtitle),
                const SizedBox(width: 4),
                Expanded(child: Text(d.lokasi, style: const TextStyle(fontFamily: 'Poppins', color: AppColors.subtitle, fontSize: 12), overflow: TextOverflow.ellipsis)),
              ]),
              const SizedBox(height: 10),
              Row(children: [
                const Icon(Icons.access_time_outlined, size: 13, color: AppColors.subtitle),
                const SizedBox(width: 4),
                Expanded(child: Text('Batas: ${d.batasKonsumsi}', style: const TextStyle(fontFamily: 'Poppins', color: AppColors.subtitle, fontSize: 11), overflow: TextOverflow.ellipsis)),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(gradient: AppColors.orangeGradient, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: AppColors.secondary.withOpacity(0.3), blurRadius: 6, offset: const Offset(0, 3))]),
                  child: const Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.volunteer_activism_rounded, color: Colors.white, size: 13),
                    SizedBox(width: 5),
                    Text('Klaim', style: TextStyle(fontFamily: 'Poppins', color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                  ]),
                ),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }

  Color _skorColor(int skor) {
    if (skor >= 75) return AppColors.primary;
    if (skor >= 50) return AppColors.secondary;
    return AppColors.danger;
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
