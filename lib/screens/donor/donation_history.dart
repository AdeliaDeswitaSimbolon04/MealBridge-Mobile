import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../config/app_colors.dart';
import '../../models/user_model.dart';
import '../../models/donation_model.dart';
import '../../services/donation_service.dart';

class DonationHistoryScreen extends StatefulWidget {
  final UserModel user;
  const DonationHistoryScreen({super.key, required this.user});

  @override
  State<DonationHistoryScreen> createState() => _DonationHistoryScreenState();
}

class _DonationHistoryScreenState extends State<DonationHistoryScreen> {
  List<DonationModel> _donations = [];
  bool _loading = true;
  String _filter = 'all';

  final List<_FilterOption> _filters = const [
    _FilterOption('all', 'Semua', Icons.list_outlined),
    _FilterOption('tersedia', 'Tersedia', Icons.check_circle_outline),
    _FilterOption('diproses', 'Diproses', Icons.hourglass_empty_rounded),
    _FilterOption('selesai', 'Selesai', Icons.done_all_rounded),
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final data = await DonationService().getDonations(
      donorId: widget.user.id.toString(),
      status: _filter == 'all' ? '' : _filter,
    );
    if (mounted) setState(() { _donations = data; _loading = false; });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffold,
      appBar: AppBar(
        title: const Text('Riwayat Donasi', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w800)),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Column(children: [
        // ── FILTER BAR ────────────────────────────────────────
        Container(
          color: AppColors.primary,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _filters.map((f) => _chipWidget(f)).toList(),
            ),
          ),
        ),

        // ── CONTENT ───────────────────────────────────────────
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
              : _donations.isEmpty
                  ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Container(padding: const EdgeInsets.all(20), decoration: const BoxDecoration(color: AppColors.primaryPale, shape: BoxShape.circle), child: const Icon(Icons.history_outlined, size: 48, color: AppColors.primary)),
                      const SizedBox(height: 16),
                      const Text('Belum ada riwayat donasi', style: TextStyle(fontFamily: 'Poppins', color: AppColors.textPrimary, fontSize: 15, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      const Text('Donasi Anda akan muncul di sini', style: TextStyle(fontFamily: 'Poppins', color: AppColors.subtitle, fontSize: 12)),
                    ]))
                  : RefreshIndicator(
                      onRefresh: _load,
                      color: AppColors.primary,
                      child: ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _donations.length,
                        itemBuilder: (_, i) => _card(_donations[i]),
                      ),
                    ),
        ),
      ]),
    );
  }

  Widget _chipWidget(_FilterOption f) {
    final selected = _filter == f.value;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: () { setState(() => _filter = f.value); _load(); },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? Colors.white : Colors.white.withOpacity(0.18),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: selected ? Colors.transparent : Colors.white.withOpacity(0.3)),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(f.icon, size: 14, color: selected ? AppColors.primary : Colors.white),
            const SizedBox(width: 6),
            Text(f.label, style: TextStyle(fontFamily: 'Poppins', color: selected ? AppColors.primary : Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
          ]),
        ),
      ),
    );
  }

  Widget _card(DonationModel d) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 3))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Photo
        ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          child: d.fotoUrl.isNotEmpty
              ? CachedNetworkImage(
                  imageUrl: d.fotoUrl, height: 120, width: double.infinity, fit: BoxFit.cover,
                  placeholder: (c, u) => Container(height: 120, color: AppColors.primaryPale, child: const Center(child: CircularProgressIndicator(color: AppColors.primary, strokeWidth: 2))),
                  errorWidget: (c, u, e) => Container(height: 120, color: AppColors.primaryPale, child: Icon(_foodIcon(d.namaMakanan), color: AppColors.primary, size: 44)),
                )
              : Container(height: 120, color: AppColors.primaryPale, child: Icon(_foodIcon(d.namaMakanan), color: AppColors.primary, size: 48)),
        ),
        Padding(
          padding: const EdgeInsets.all(14),
          child: Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(d.namaMakanan, style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w700, fontSize: 15, color: AppColors.textPrimary)),
              const SizedBox(height: 5),
              Row(children: [
                const Icon(Icons.restaurant_menu_outlined, size: 12, color: AppColors.subtitle),
                const SizedBox(width: 4),
                Text('${d.jumlahPorsi} porsi', style: const TextStyle(fontFamily: 'Poppins', color: AppColors.subtitle, fontSize: 11)),
                const SizedBox(width: 10),
                const Icon(Icons.location_on_outlined, size: 12, color: AppColors.subtitle),
                const SizedBox(width: 4),
                Expanded(child: Text(d.lokasi, style: const TextStyle(fontFamily: 'Poppins', color: AppColors.subtitle, fontSize: 11), overflow: TextOverflow.ellipsis)),
              ]),
              const SizedBox(height: 4),
              Row(children: [
                const Icon(Icons.access_time_outlined, size: 12, color: AppColors.subtitle),
                const SizedBox(width: 4),
                Flexible(child: Text('Batas: ${d.batasKonsumsi}', style: const TextStyle(fontFamily: 'Poppins', color: AppColors.subtitle, fontSize: 11), overflow: TextOverflow.ellipsis)),
              ]),
            ])),
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(color: d.statusColor.withOpacity(0.12), borderRadius: BorderRadius.circular(20)),
              child: Text(d.statusLabel, style: TextStyle(fontFamily: 'Poppins', color: d.statusColor, fontWeight: FontWeight.w700, fontSize: 11)),
            ),
          ]),
        ),
      ]),
    );
  }

  IconData _foodIcon(String name) {
    final n = name.toLowerCase();
    if (n.contains('nasi') || n.contains('rice')) return Icons.rice_bowl_outlined;
    if (n.contains('roti') || n.contains('bread')) return Icons.breakfast_dining_outlined;
    if (n.contains('ayam') || n.contains('chicken')) return Icons.kebab_dining_outlined;
    if (n.contains('sayur')) return Icons.eco_outlined;
    if (n.contains('buah')) return Icons.local_florist_outlined;
    if (n.contains('kue') || n.contains('cake')) return Icons.cake_outlined;
    return Icons.fastfood_outlined;
  }
}

class _FilterOption {
  final String value;
  final String label;
  final IconData icon;
  const _FilterOption(this.value, this.label, this.icon);
}
