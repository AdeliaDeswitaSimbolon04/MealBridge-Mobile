import 'package:flutter/material.dart';
import '../../config/app_colors.dart';
import '../../models/review_model.dart';
import '../../services/review_service.dart';

/// Halaman Statistik Lengkap — diakses dari Admin Dashboard
/// Menampilkan semua metrik platform secara detail
class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({super.key});

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  StatsModel? _stats;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final s = await ReviewService().getStats();
    if (mounted) setState(() { _stats = s; _loading = false; });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF8F5),
      appBar: AppBar(
        title: const Text('Statistik Platform'),
        backgroundColor: const Color(0xFF6A1B9A),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _load),
        ],
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF6A1B9A)))
          : _stats == null
              ? const Center(
                  child: Text('Gagal memuat statistik',
                      style: TextStyle(color: AppColors.subtitle)))
              : RefreshIndicator(
                  onRefresh: _load,
                  color: const Color(0xFF6A1B9A),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Header banner
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF6A1B9A), Color(0xFFAB47BC)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: const [
                              Icon(Icons.bar_chart,
                                  color: Colors.white, size: 36),
                              SizedBox(height: 8),
                              Text('Statistik Real-Time',
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold)),
                              Text('Data langsung dari database MealBridge',
                                  style: TextStyle(
                                      color: Colors.white70, fontSize: 12)),
                            ],
                          ),
                        ),

                        const SizedBox(height: 20),

                        // Users section
                        _sectionTitle('👥 Pengguna'),
                        Row(children: [
                          _statCard('Total Donatur',
                              '${_stats!.totalDonatur}',
                              Icons.store, const Color(0xFFE8675A)),
                          const SizedBox(width: 12),
                          _statCard('Total Penerima',
                              '${_stats!.totalPenerima}',
                              Icons.groups, const Color(0xFF42A5F5)),
                        ]),

                        const SizedBox(height: 16),

                        // Donations section
                        _sectionTitle('🍱 Donasi'),
                        Row(children: [
                          _statCard('Total Donasi',
                              '${_stats!.totalDonasi}',
                              Icons.volunteer_activism, const Color(0xFF4CAF50)),
                          const SizedBox(width: 12),
                          _statCard('Aktif Sekarang',
                              '${_stats!.donasiAktif}',
                              Icons.timer, const Color(0xFF00BCD4)),
                        ]),
                        const SizedBox(height: 12),
                        Row(children: [
                          _statCard('Distribusi Selesai',
                              '${_stats!.totalDistribusi}',
                              Icons.check_circle, const Color(0xFF4CAF50)),
                          const SizedBox(width: 12),
                          _statCard('Porsi Tersalurkan',
                              '${_stats!.totalPorsiTersalurkan}',
                              Icons.restaurant, const Color(0xFFFF9800)),
                        ]),

                        const SizedBox(height: 16),

                        // SDGs section
                        _sectionTitle('🌱 Dampak SDGs'),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF2E7D32), Color(0xFF66BB6A)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Column(children: [
                            const Icon(Icons.eco,
                                color: Colors.white, size: 40),
                            const SizedBox(height: 8),
                            const Text('Food Waste Terselamatkan',
                                style: TextStyle(
                                    color: Colors.white70, fontSize: 13)),
                            Text(
                              '${_stats!.foodWasteSavedKg.toStringAsFixed(1)} Kg',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 40,
                                  fontWeight: FontWeight.bold),
                            ),
                            const Text('Estimasi 0.3 kg per porsi',
                                style: TextStyle(
                                    color: Colors.white60, fontSize: 11)),
                          ]),
                        ),

                        const SizedBox(height: 16),

                        // SDG Goals progress
                        _sectionTitle('🎯 Kontribusi SDGs'),
                        _sdgProgress(
                          'SDG 2: Zero Hunger',
                          'Porsi makanan tersalurkan',
                          _stats!.totalPorsiTersalurkan,
                          500,  // target
                          const Color(0xFFFDD835),
                        ),
                        const SizedBox(height: 10),
                        _sdgProgress(
                          'SDG 12: Responsible Consumption',
                          'Kg food waste terselamatkan',
                          _stats!.foodWasteSavedKg.toInt(),
                          200,  // target
                          const Color(0xFFBF360C),
                        ),

                        const SizedBox(height: 20),
                      ],
                    ),
                  ),
                ),
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(title,
          style: const TextStyle(
              fontSize: 16, fontWeight: FontWeight.bold)),
    );
  }

  Widget _statCard(
      String label, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Column(children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(height: 8),
          Text(value,
              style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: color)),
          Text(label,
              style: const TextStyle(
                  fontSize: 11, color: AppColors.subtitle),
              textAlign: TextAlign.center),
        ]),
      ),
    );
  }

  Widget _sdgProgress(
      String title, String subtitle, int value, int target, Color color) {
    final pct = (value / target).clamp(0.0, 1.0);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start,
          children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
          Text(title,
              style: const TextStyle(
                  fontWeight: FontWeight.bold, fontSize: 13)),
          Text('$value / $target',
              style: TextStyle(
                  color: color, fontWeight: FontWeight.bold, fontSize: 13)),
        ]),
        const SizedBox(height: 4),
        Text(subtitle,
            style: const TextStyle(
                color: AppColors.subtitle, fontSize: 11)),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: pct,
            minHeight: 10,
            backgroundColor: color.withOpacity(0.15),
            valueColor: AlwaysStoppedAnimation(color),
          ),
        ),
        const SizedBox(height: 4),
        Text('${(pct * 100).toStringAsFixed(1)}% dari target',
            style: const TextStyle(
                color: AppColors.subtitle, fontSize: 11)),
      ]),
    );
  }
}
