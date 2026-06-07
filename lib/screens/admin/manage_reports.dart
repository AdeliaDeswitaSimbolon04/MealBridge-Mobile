import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../config/api_config.dart';
import '../../config/app_colors.dart';
import '../../models/donation_model.dart';
import '../../models/claim_model.dart';
import '../../services/donation_service.dart';

/// Halaman Kelola Laporan — digunakan Admin untuk memantau
/// semua klaim dan donasi yang sedang berjalan
class ManageReportsScreen extends StatefulWidget {
  const ManageReportsScreen({super.key});

  @override
  State<ManageReportsScreen> createState() => _ManageReportsScreenState();
}

class _ManageReportsScreenState extends State<ManageReportsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;
  List<DonationModel> _allDonations = [];
  List<ClaimModel>    _allClaims    = [];
  bool _loadingDon = true;
  bool _loadingClaim = true;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
    _loadAll();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadAll() {
    return Future.wait([_loadDonations(), _loadClaims()]);
  }

  Future<void> _loadDonations() async {
    setState(() => _loadingDon = true);
    final data = await DonationService().getDonations(status: 'all');
    if (mounted) setState(() { _allDonations = data; _loadingDon = false; });
  }

  Future<void> _loadClaims() async {
    setState(() => _loadingClaim = true);
    try {
      final uri = Uri.parse(ApiConfig.getClaims);
      final res = await http.get(uri).timeout(const Duration(seconds: 15));
      final data = jsonDecode(res.body);
      if (data['success'] == true && mounted) {
        setState(() {
          _allClaims = List<ClaimModel>.from(
              data['data'].map((e) => ClaimModel.fromJson(e)));
          _loadingClaim = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadingClaim = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF8F5),
      appBar: AppBar(
        title: const Text('Kelola Laporan'),
        backgroundColor: const Color(0xFF6A1B9A),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadAll,
          ),
        ],
        bottom: TabBar(
          controller: _tabCtrl,
          indicatorColor: Colors.white,
          tabs: [
            Tab(
              icon: const Icon(Icons.volunteer_activism),
              text: 'Donasi (${_allDonations.length})',
            ),
            Tab(
              icon: const Icon(Icons.handshake),
              text: 'Klaim (${_allClaims.length})',
            ),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabCtrl,
        children: [
          _donationsTab(),
          _claimsTab(),
        ],
      ),
    );
  }

  // ─── TAB DONASI ──────────────────────────────────────────────────
  Widget _donationsTab() {
    if (_loadingDon) {
      return const Center(
          child: CircularProgressIndicator(color: Color(0xFF6A1B9A)));
    }
    if (_allDonations.isEmpty) {
      return _emptyState('Belum ada data donasi', Icons.volunteer_activism);
    }

    // Group by status
    final Map<String, List<DonationModel>> grouped = {};
    for (final d in _allDonations) {
      if (!grouped.containsKey(d.status)) grouped[d.status] = [];
      grouped[d.status]!.add(d);
    }

    return RefreshIndicator(
      onRefresh: _loadDonations,
      color: const Color(0xFF6A1B9A),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Summary chips
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: grouped.entries.map((e) {
              final d = DonationModel.fromJson({'status': e.key, 'id': '0',
                'donor_id': '0', 'nama_makanan': '', 'deskripsi': '',
                'jumlah_porsi': '0', 'foto': '', 'lokasi': '',
                'jam_dibuat': '', 'batas_konsumsi': '', 'kalori': '0',
                'protein': '0', 'karbohidrat': '0', 'lemak': '0',
                'skor_kelayakan': '0', 'donor_nama': '', 'donor_telepon': '',
                'created_at': ''});
              return Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: d.statusColor.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: d.statusColor.withOpacity(0.3)),
                ),
                child: Text(
                  '${d.statusLabel}: ${e.value.length}',
                  style: TextStyle(
                    color: d.statusColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          ..._allDonations.map(_donationRow),
        ],
      ),
    );
  }

  Widget _donationRow(DonationModel d) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: d.statusColor.withOpacity(0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(Icons.fastfood, color: d.statusColor, size: 22),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start,
              children: [
            Text(d.namaMakanan,
                style: const TextStyle(fontWeight: FontWeight.bold)),
            Text('${d.jumlahPorsi} porsi • ${d.lokasi}',
                style: const TextStyle(
                    fontSize: 12, color: AppColors.subtitle),
                maxLines: 1, overflow: TextOverflow.ellipsis),
            Text('Donatur: ${d.donorNama}',
                style: const TextStyle(
                    fontSize: 11, color: AppColors.subtitle)),
          ]),
        ),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: d.statusColor.withOpacity(0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(d.statusLabel,
                style: TextStyle(
                    color: d.statusColor,
                    fontSize: 11,
                    fontWeight: FontWeight.bold)),
          ),
          const SizedBox(height: 4),
          Text('${d.skorKelayakan}% layak',
              style: const TextStyle(fontSize: 10, color: AppColors.subtitle)),
        ]),
      ]),
    );
  }

  // ─── TAB KLAIM ───────────────────────────────────────────────────
  Widget _claimsTab() {
    if (_loadingClaim) {
      return const Center(
          child: CircularProgressIndicator(color: Color(0xFF6A1B9A)));
    }
    if (_allClaims.isEmpty) {
      return _emptyState('Belum ada data klaim', Icons.handshake);
    }
    return RefreshIndicator(
      onRefresh: _loadClaims,
      color: const Color(0xFF6A1B9A),
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _allClaims.length,
        itemBuilder: (_, i) => _claimRow(_allClaims[i]),
      ),
    );
  }

  Widget _claimRow(ClaimModel c) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start,
          children: [
        Row(children: [
          Expanded(
            child: Text(c.namaMakanan,
                style: const TextStyle(fontWeight: FontWeight.bold)),
          ),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: c.statusColor.withOpacity(0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(c.statusLabel,
                style: TextStyle(
                    color: c.statusColor,
                    fontSize: 11,
                    fontWeight: FontWeight.bold)),
          ),
        ]),
        const SizedBox(height: 6),
        Row(children: [
          const Icon(Icons.store, size: 13, color: AppColors.subtitle),
          const SizedBox(width: 4),
          Text('Donatur: ${c.donorNama}',
              style: const TextStyle(fontSize: 12, color: AppColors.subtitle)),
        ]),
        const SizedBox(height: 2),
        Row(children: [
          const Icon(Icons.groups, size: 13, color: AppColors.subtitle),
          const SizedBox(width: 4),
          Text('Penerima: ${c.receiverNama}',
              style: const TextStyle(fontSize: 12, color: AppColors.subtitle)),
        ]),
        if (c.pesan.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text('"${c.pesan}"',
              style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.subtitle,
                  fontStyle: FontStyle.italic)),
        ],
      ]),
    );
  }

  Widget _emptyState(String msg, IconData icon) {
    return Center(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 80, color: AppColors.border),
        const SizedBox(height: 12),
        Text(msg, style: const TextStyle(color: AppColors.subtitle,
            fontSize: 16)),
      ]),
    );
  }
}
