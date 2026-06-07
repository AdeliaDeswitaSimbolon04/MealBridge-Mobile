import 'package:flutter/material.dart';
import '../../config/app_colors.dart';
import '../../models/review_model.dart';
import '../../services/review_service.dart';

class SdgsDashboard extends StatefulWidget {
  const SdgsDashboard({super.key});

  @override
  State<SdgsDashboard> createState() => _SdgsDashboardState();
}

class _SdgsDashboardState extends State<SdgsDashboard>
    with SingleTickerProviderStateMixin {
  StatsModel? _stats;
  bool _loading = true;
  late AnimationController _animCtrl;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 800));
    _fadeAnim =
        CurvedAnimation(parent: _animCtrl, curve: Curves.easeIn);
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final s = await ReviewService().getStats();
    if (mounted) {
      setState(() { _stats = s; _loading = false; });
      _animCtrl.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffold,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 220,
            pinned: true,
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(
                  gradient: AppColors.primaryGradient,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SizedBox(height: 40),
                    const Icon(Icons.public, size: 55, color: Colors.white),
                    const SizedBox(height: 10),
                    const Text('Dashboard SDGs',
                        style: TextStyle(
                            fontFamily: 'Poppins',
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    const Text(
                      'SDG 2: Zero Hunger  •  SDG 12: Responsible Consumption',
                      style:
                          TextStyle(fontFamily: 'Poppins', color: Colors.white70, fontSize: 12),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: _loading
                ? const Padding(
                    padding: EdgeInsets.all(50),
                    child: Center(
                      child: CircularProgressIndicator(
                          color: AppColors.primary),
                    ),
                  )
                : _stats == null
                    ? const Center(
                        child: Padding(
                        padding: EdgeInsets.all(30),
                        child: Text(
                            'Tidak dapat memuat data. Pastikan XAMPP aktif.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontFamily: 'Poppins', color: AppColors.subtitle)),
                      ))
                    : FadeTransition(
                        opacity: _fadeAnim,
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(children: [
                            // SDG 2 Section
                            _sdgHeader('🎯 SDG 2: Zero Hunger',
                                'Menghapus kelaparan, mencapai ketahanan pangan',
                                AppColors.secondary),

                            const SizedBox(height: 12),

                            Row(children: [
                              _bigStatCard(
                                  'Porsi Tersalurkan',
                                  '${_stats!.totalPorsiTersalurkan}',
                                  Icons.restaurant_outlined,
                                  AppColors.primary),
                              const SizedBox(width: 12),
                              _bigStatCard(
                                  'Donasi Selesai',
                                  '${_stats!.totalDistribusi}',
                                  Icons.check_circle_outline,
                                  AppColors.primary),
                            ]),

                            const SizedBox(height: 12),

                            Row(children: [
                              _bigStatCard(
                                  'Donatur Aktif',
                                  '${_stats!.totalDonatur}',
                                  Icons.store_outlined,
                                  AppColors.secondary),
                              const SizedBox(width: 12),
                              _bigStatCard(
                                  'Penerima',
                                  '${_stats!.totalPenerima}',
                                  Icons.groups_outlined,
                                  AppColors.secondary),
                            ]),

                            const SizedBox(height: 20),

                            // SDG 12 Section
                            _sdgHeader(
                                '♻️ SDG 12: Responsible Consumption',
                                'Konsumsi dan produksi yang bertanggung jawab',
                                AppColors.primary),

                            const SizedBox(height: 12),

                            _foodWasteBanner(),

                            const SizedBox(height: 12),

                            Row(children: [
                              _bigStatCard(
                                  'Total Donasi',
                                  '${_stats!.totalDonasi}',
                                  Icons.volunteer_activism_outlined,
                                  AppColors.secondary),
                              const SizedBox(width: 12),
                              _bigStatCard(
                                  'Aktif Sekarang',
                                  '${_stats!.donasiAktif}',
                                  Icons.timer_outlined,
                                  AppColors.primary),
                            ]),

                            const SizedBox(height: 20),

                            // Impact statement
                            _impactCard(),

                            const SizedBox(height: 20),
                          ]),
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _sdgHeader(String title, String sub, Color accent) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: accent.withOpacity(0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accent.withOpacity(0.25)),
      ),
      child: Row(children: [
        Container(
          width: 6,
          height: 40,
          decoration: BoxDecoration(
              color: accent, borderRadius: BorderRadius.circular(3)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textPrimary)),
                Text(sub,
                    style: const TextStyle(
                        fontFamily: 'Poppins',
                        color: AppColors.textSecondary, fontSize: 11)),
              ]),
        ),
      ]),
    );
  }

  Widget _bigStatCard(
      String label, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.02),
                blurRadius: 8,
                offset: const Offset(0, 2))
          ],
        ),
        child: Column(children: [
          Icon(icon, color: color, size: 32),
          const SizedBox(height: 8),
          Text(value,
              style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: color)),
          const SizedBox(height: 4),
          Text(label,
              style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 11, color: AppColors.subtitle),
              textAlign: TextAlign.center),
        ]),
      ),
    );
  }

  Widget _foodWasteBanner() {
    if (_stats == null) return const SizedBox();
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF4CAF50), Color(0xFF81C784)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
              color: Colors.green.withOpacity(0.15),
              blurRadius: 10,
              offset: const Offset(0, 4))
        ]
      ),
      child: Row(children: [
        const Icon(Icons.eco, color: Colors.white, size: 50),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Food Waste Terselamatkan',
                    style: TextStyle(
                        fontFamily: 'Poppins',
                        color: Colors.white70, fontSize: 13)),
                Text(
                  '${_stats!.foodWasteSavedKg.toStringAsFixed(1)} Kg',
                  style: const TextStyle(
                      fontFamily: 'Poppins',
                      color: Colors.white,
                      fontSize: 34,
                      fontWeight: FontWeight.bold),
                ),
                const Text('Estimasi berdasarkan 0.3 kg per porsi',
                    style: TextStyle(
                        fontFamily: 'Poppins',
                        color: Colors.white60, fontSize: 11)),
              ]),
        ),
      ]),
    );
  }

  Widget _impactCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.02),
              blurRadius: 8)
        ],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start,
          children: [
        const Text('💡 Dampak Nyata MealBridge',
            style:
                TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.textPrimary)),
        const SizedBox(height: 12),
        _impactRow('🌾',
            'Mengurangi kelaparan dengan mendistribusikan makanan berlebih'),
        _impactRow('♻️',
            'Mengurangi limbah makanan dari restoran dan katering'),
        _impactRow('🤝',
            'Menghubungkan donatur dengan komunitas yang membutuhkan'),
        _impactRow('📊',
            'Mendukung pencapaian SDG 2 (Zero Hunger) dan SDG 12 (Responsible Consumption)'),
      ]),
    );
  }

  Widget _impactRow(String emoji, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(emoji, style: const TextStyle(fontSize: 18)),
        const SizedBox(width: 10),
        Expanded(
          child: Text(text,
              style: const TextStyle(
                  fontFamily: 'Poppins',
                  color: AppColors.textPrimary,
                  height: 1.4,
                  fontSize: 13)),
        ),
      ]),
    );
  }
}
