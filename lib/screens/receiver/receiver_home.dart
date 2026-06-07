import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../config/app_colors.dart';
import '../../models/user_model.dart';
import '../../models/donation_model.dart';
import '../../services/donation_service.dart';
import '../../services/auth_service.dart';
import '../../widgets/notification_bell.dart';
import '../../widgets/app_dialogs.dart';
import '../auth/login_screen.dart';
import '../profile/profile_screen.dart';
import '../shared/sdgs_dashboard.dart';
import '../shared/donor_search_screen.dart';
import 'donation_list_screen.dart';
import 'donation_detail_screen.dart';
import 'donation_map.dart';
import 'my_claims.dart';

import '../../services/session_manager.dart';

class ReceiverHome extends StatefulWidget {
  final UserModel user;
  const ReceiverHome({super.key, required this.user});

  @override
  State<ReceiverHome> createState() => _ReceiverHomeState();
}

class _ReceiverHomeState extends State<ReceiverHome> with SingleTickerProviderStateMixin {
  late UserModel _currentUser;
  List<DonationModel> _recent = [];
  bool _loading = true;
  int _aktif = 0;
  int _totalPorsi = 0;

  late AnimationController _animCtrl;
  late Animation<double> _fade;
  late Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _currentUser = widget.user;
    _animCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));
    _fade  = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
    _slide = Tween<Offset>(begin: const Offset(0, 0.08), end: Offset.zero)
        .animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOutCubic));
    _load();
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final sessionUser = await SessionManager.getUser();
    if (sessionUser != null && mounted) {
      setState(() {
        _currentUser = sessionUser;
      });
    }
    setState(() => _loading = true);
    final data = await DonationService().getDonations(status: 'tersedia');
    int porsi = 0;
    for (final d in data) { porsi += d.jumlahPorsi; }
    if (mounted) {
      setState(() {
        _recent = data.take(5).toList();
        _aktif = data.length;
        _totalPorsi = porsi;
        _loading = false;
      });
      _animCtrl.forward(from: 0);
    }
  }

  void _logout() async {
    final confirm = await showLogoutConfirm(context);
    if (!confirm || !mounted) return;
    await AuthService().logout();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const LoginScreen()), (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffold,
      body: RefreshIndicator(
        onRefresh: _load,
        color: AppColors.primary,
        child: CustomScrollView(
          slivers: [
            // ── SLIVER APP BAR ──────────────────────────────────
            SliverAppBar(
              expandedHeight: 200,
              pinned: true,
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              elevation: 0,
              actions: [
                const NotificationBell(),
                IconButton(
                  icon: _currentUser.foto.isNotEmpty
                      ? CircleAvatar(radius: 14, backgroundImage: CachedNetworkImageProvider(_currentUser.fotoUrl))
                      : const Icon(Icons.account_circle_outlined),
                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ProfileScreen(user: _currentUser))).then((_) => _load()),
                  tooltip: 'Profil',
                ),
                IconButton(icon: const Icon(Icons.logout_rounded), onPressed: _logout, tooltip: 'Keluar'),
              ],
              flexibleSpace: FlexibleSpaceBar(
                background: Container(
                  decoration: const BoxDecoration(gradient: AppColors.primaryGradient),
                  padding: const EdgeInsets.fromLTRB(20, 60, 20, 20),
                  child: Stack(children: [
                    Positioned(top: -20, right: -20, child: Container(width: 130, height: 130, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withOpacity(0.08)))),
                    Positioned(bottom: -10, left: -10, child: Container(width: 80, height: 80, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withOpacity(0.06)))),
                    Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.end, children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(color: Colors.white.withOpacity(0.22), borderRadius: BorderRadius.circular(20)),
                        child: Row(mainAxisSize: MainAxisSize.min, children: const [
                          Icon(Icons.people_outline, color: Colors.white, size: 13),
                          SizedBox(width: 5),
                          Text('Penerima', style: TextStyle(fontFamily: 'Poppins', color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
                        ]),
                      ),
                      const SizedBox(height: 8),
                      Text('Halo, ${_currentUser.nama.split(' ').first}!', style: const TextStyle(fontFamily: 'Poppins', color: Colors.white70, fontSize: 13)),
                      const SizedBox(height: 2),
                      const Text('Temukan Makanan\n& Bantu Sesama', style: TextStyle(fontFamily: 'Poppins', color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800, height: 1.3)),
                    ]),
                  ]),
                ),
              ),
            ),

            SliverToBoxAdapter(
              child: _loading
                  ? const Padding(padding: EdgeInsets.all(60), child: Center(child: CircularProgressIndicator(color: AppColors.primary)))
                  : FadeTransition(opacity: _fade,
                      child: SlideTransition(position: _slide,
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(children: [
                            // ── STATS ROW ─────────────────────────
                            Row(children: [
                              _statCard('Donasi Aktif', '$_aktif', Icons.volunteer_activism_outlined, AppColors.primary),
                              const SizedBox(width: 10),
                              _statCard('Porsi Tersedia', '$_totalPorsi', Icons.restaurant_menu_outlined, AppColors.secondary),
                            ]),
                            const SizedBox(height: 20),

                            // ── CARI DONASI HERO BUTTON ────────────
                            GestureDetector(
                              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DonationListScreen(user: _currentUser))).then((_) => _load()),
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  gradient: AppColors.primaryGradient,
                                  borderRadius: BorderRadius.circular(24),
                                  boxShadow: [BoxShadow(color: AppColors.primary.withOpacity(0.4), blurRadius: 20, offset: const Offset(0, 8))],
                                ),
                                child: Row(children: [
                                  Container(
                                    width: 56, height: 56,
                                    decoration: BoxDecoration(color: Colors.white.withOpacity(0.22), borderRadius: BorderRadius.circular(14)),
                                    child: const Icon(Icons.search_rounded, color: Colors.white, size: 30),
                                  ),
                                  const SizedBox(width: 16),
                                  const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                    Text('Cari Donasi', style: TextStyle(fontFamily: 'Poppins', color: Colors.white, fontWeight: FontWeight.w800, fontSize: 17)),
                                    SizedBox(height: 3),
                                    Text('Temukan makanan tersedia di sekitar Anda', style: TextStyle(fontFamily: 'Poppins', color: Colors.white70, fontSize: 11)),
                                  ])),
                                  Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), shape: BoxShape.circle),
                                    child: const Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 18),
                                  ),
                                ]),
                              ),
                            ),
                            const SizedBox(height: 14),

                            // ── QUICK ACTION GRID ──────────────────
                            GridView.count(
                              crossAxisCount: 4,
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              crossAxisSpacing: 8,
                              mainAxisSpacing: 8,
                              childAspectRatio: 0.85,
                              children: [
                                _quickAction(
                                  label: 'Klaim Saya',
                                  icon: Icons.inbox_outlined,
                                  bg: AppColors.secondaryPale,
                                  fg: AppColors.secondary,
                                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => MyClaimsScreen(user: _currentUser))),
                                ),
                                _quickAction(
                                  label: 'Peta Donasi',
                                  icon: Icons.map_outlined,
                                  bg: const Color(0xFFE8F5E9),
                                  fg: const Color(0xFF2E7D32),
                                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DonationMapScreen(user: _currentUser))),
                                ),
                                _quickAction(
                                  label: 'Dashboard SDGs',
                                  icon: Icons.analytics_outlined,
                                  bg: const Color(0xFFE8F0FE),
                                  fg: const Color(0xFF3F51B5),
                                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SdgsDashboard())),
                                ),
                                _quickAction(
                                  label: 'Cari Donatur',
                                  icon: Icons.store_outlined,
                                  bg: const Color(0xFFFFF3E0),
                                  fg: const Color(0xFFE65100),
                                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DonorSearchScreen(currentUser: _currentUser))),
                                ),
                              ],
                            ),
                            const SizedBox(height: 24),

                            // ── SECTION HEADER ─────────────────────
                            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                              const Text('Donasi Terbaru', style: TextStyle(fontFamily: 'Poppins', fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
                              GestureDetector(
                                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DonationListScreen(user: _currentUser))),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryPale,
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(color: AppColors.primary.withOpacity(0.2)),
                                  ),
                                  child: const Row(mainAxisSize: MainAxisSize.min, children: [
                                    Text('Lihat Semua', style: TextStyle(fontFamily: 'Poppins', fontSize: 11, color: AppColors.primary, fontWeight: FontWeight.w700)),
                                    SizedBox(width: 4),
                                    Icon(Icons.arrow_forward_ios_rounded, size: 10, color: AppColors.primary),
                                  ]),
                                ),
                              ),
                            ]),
                            const SizedBox(height: 12),

                            if (_recent.isEmpty)
                              Container(
                                padding: const EdgeInsets.all(32), width: double.infinity,
                                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppColors.border)),
                                child: Column(children: [
                                  Container(padding: const EdgeInsets.all(16), decoration: const BoxDecoration(color: AppColors.primaryPale, shape: BoxShape.circle), child: const Icon(Icons.restaurant_menu_outlined, color: AppColors.primary, size: 36)),
                                  const SizedBox(height: 12),
                                  const Text('Belum ada donasi tersedia', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                                  const SizedBox(height: 4),
                                  const Text('Coba lagi beberapa saat lagi!', style: TextStyle(fontFamily: 'Poppins', color: AppColors.subtitle, fontSize: 12)),
                                ]),
                              )
                            else
                              ..._recent.map((d) => _donationCard(d)),

                            const SizedBox(height: 20),
                          ]),
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statCard(String label, String value, IconData icon, Color color) {
    return Expanded(child: Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white, borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withOpacity(0.15)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(children: [
        Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: color.withOpacity(0.1), shape: BoxShape.circle), child: Icon(icon, color: color, size: 20)),
        const SizedBox(height: 6),
        Text(value, style: TextStyle(fontFamily: 'Poppins', fontSize: 22, fontWeight: FontWeight.w800, color: color)),
        Text(label, style: const TextStyle(fontFamily: 'Poppins', fontSize: 11, color: AppColors.subtitle), textAlign: TextAlign.center),
      ]),
    ));
  }

  Widget _quickAction({required String label, required IconData icon, required Color bg, required Color fg, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: bg, borderRadius: BorderRadius.circular(18),
          border: Border.all(color: fg.withOpacity(0.2)),
          boxShadow: [BoxShadow(color: fg.withOpacity(0.06), blurRadius: 8, offset: const Offset(0, 3))],
        ),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: fg.withOpacity(0.12), shape: BoxShape.circle), child: Icon(icon, color: fg, size: 22)),
          const SizedBox(height: 6),
          Text(label, style: TextStyle(fontFamily: 'Poppins', fontSize: 10, fontWeight: FontWeight.w700, color: fg), textAlign: TextAlign.center, maxLines: 2),
          const SizedBox(height: 2),
          Icon(Icons.arrow_forward_ios_rounded, size: 8, color: fg.withOpacity(0.5)),
        ]),
      ),
    );
  }

  Widget _donationCard(DonationModel d) {
    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(
          builder: (_) => DonationDetailScreen(donation: d, user: _currentUser))).then((_) => _load()),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 3))],
        ),
        child: Row(children: [
          // Photo / icon
          ClipRRect(
            borderRadius: const BorderRadius.horizontal(left: Radius.circular(18)),
            child: SizedBox(width: 80, height: 80,
              child: d.fotoUrl.isNotEmpty
                  ? CachedNetworkImage(
                      imageUrl: d.fotoUrl, fit: BoxFit.cover,
                      placeholder: (c, u) => Container(color: AppColors.primaryPale, child: const Center(child: CircularProgressIndicator(color: AppColors.primary, strokeWidth: 2))),
                      errorWidget: (c, u, e) => Container(color: AppColors.primaryPale, child: Icon(_foodIcon(d.namaMakanan), color: AppColors.primary, size: 32)),
                    )
                  : Container(color: AppColors.primaryPale, child: Icon(_foodIcon(d.namaMakanan), color: AppColors.primary, size: 36)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(d.namaMakanan, style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w700, fontSize: 14, color: AppColors.textPrimary), maxLines: 1, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 4),
              Row(children: [
                const Icon(Icons.restaurant_menu_outlined, size: 12, color: AppColors.subtitle),
                const SizedBox(width: 4),
                Text('${d.jumlahPorsi} porsi', style: const TextStyle(fontFamily: 'Poppins', fontSize: 11, color: AppColors.subtitle)),
                const SizedBox(width: 8),
                const Icon(Icons.star_rounded, size: 12, color: Colors.amber),
                const SizedBox(width: 3),
                Text('${d.skorKelayakan}%', style: const TextStyle(fontFamily: 'Poppins', fontSize: 11, color: AppColors.subtitle, fontWeight: FontWeight.w600)),
              ]),
              const SizedBox(height: 4),
              Row(children: [
                const Icon(Icons.location_on_outlined, size: 12, color: AppColors.subtitle),
                const SizedBox(width: 4),
                Expanded(child: Text(d.lokasi, style: const TextStyle(fontFamily: 'Poppins', fontSize: 11, color: AppColors.subtitle), maxLines: 1, overflow: TextOverflow.ellipsis)),
              ]),
            ]),
          )),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: d.statusColor.withOpacity(0.12), borderRadius: BorderRadius.circular(20)),
                child: Text(d.statusLabel, style: TextStyle(fontFamily: 'Poppins', color: d.statusColor, fontSize: 10, fontWeight: FontWeight.w700)),
              ),
              const SizedBox(height: 6),
              const Icon(Icons.arrow_forward_ios_rounded, size: 12, color: AppColors.subtitle),
            ]),
          ),
        ]),
      ),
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
