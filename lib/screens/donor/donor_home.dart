import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../config/app_colors.dart';
import '../../models/user_model.dart';
import '../../services/donation_service.dart';
import '../../services/auth_service.dart';
import '../../models/donation_model.dart';
import '../../widgets/notification_bell.dart';
import '../../widgets/app_dialogs.dart';
import '../auth/login_screen.dart';
import '../profile/profile_screen.dart';
import '../shared/sdgs_dashboard.dart';
import 'add_donation.dart';
import 'donation_history.dart';
import 'incoming_claims.dart';

import '../../services/session_manager.dart';

class DonorHome extends StatefulWidget {
  final UserModel user;
  const DonorHome({super.key, required this.user});
  @override
  State<DonorHome> createState() => _DonorHomeState();
}

class _DonorHomeState extends State<DonorHome> with SingleTickerProviderStateMixin {
  late UserModel _currentUser;
  List<DonationModel> _myDonations = [];
  bool _loading = true;
  int _total = 0, _aktif = 0, _selesai = 0;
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
  void dispose() { _animCtrl.dispose(); super.dispose(); }

  Future<void> _load() async {
    final sessionUser = await SessionManager.getUser();
    if (sessionUser != null && mounted) {
      setState(() {
        _currentUser = sessionUser;
      });
    }
    setState(() => _loading = true);
    final data = await DonationService().getDonations(donorId: _currentUser.id.toString(), status: 'all');
    int aktif = 0, selesai = 0;
    for (final d in data) {
      if (d.status == 'tersedia' || d.status == 'diproses') aktif++;
      if (d.status == 'selesai') selesai++;
    }
    if (mounted) {
      setState(() {
        _myDonations = data.take(4).toList();
        _total = data.length; _aktif = aktif; _selesai = selesai;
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
      // ── FLOATING ACTION BUTTON ──────────────────────────────
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(context, MaterialPageRoute(
            builder: (_) => AddDonationScreen(user: _currentUser))).then((_) => _load()),
        backgroundColor: AppColors.secondary,
        foregroundColor: Colors.white,
        elevation: 6,
        icon: const Icon(Icons.add_circle_outline_rounded, size: 22),
        label: const Text('Tambah Donasi', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w700, fontSize: 14)),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        color: AppColors.primary,
        child: CustomScrollView(slivers: [
          // ── APP BAR ──────────────────────────────────────────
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
                    ? CircleAvatar(
                        radius: 14,
                        backgroundImage: CachedNetworkImageProvider(_currentUser.fotoUrl),
                      )
                    : const Icon(Icons.account_circle_outlined),
                onPressed: () => Navigator.push(context, MaterialPageRoute(
                    builder: (_) => ProfileScreen(user: _currentUser))).then((_) => _load()),
                tooltip: 'Profil',
              ),
              IconButton(
                icon: const Icon(Icons.logout_rounded),
                onPressed: _logout,
                tooltip: 'Keluar',
              ),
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
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        const Icon(Icons.store_outlined, color: Colors.white, size: 13),
                        const SizedBox(width: 5),
                        const Text('Donatur', style: TextStyle(fontFamily: 'Poppins', color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
                      ]),
                    ),
                    const SizedBox(height: 8),
                    Text('Halo, ${_currentUser.nama.split(' ').first}!',
                        style: const TextStyle(fontFamily: 'Poppins', color: Colors.white70, fontSize: 13)),
                    const SizedBox(height: 2),
                    const Text('Yuk berbagi makanan\nhari ini', style: TextStyle(fontFamily: 'Poppins', color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800, height: 1.3)),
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
                      child: Padding(padding: const EdgeInsets.all(16),
                        child: Column(children: [
                          // ── STATS ROW ───────────────────────────────
                          Row(children: [
                            _statCard('Total', '$_total', Icons.volunteer_activism_outlined, AppColors.primary),
                            const SizedBox(width: 10),
                            _statCard('Aktif', '$_aktif', Icons.timer_outlined, AppColors.secondary),
                            const SizedBox(width: 10),
                            _statCard('Selesai', '$_selesai', Icons.check_circle_outline, const Color(0xFF64B5A0)),
                          ]),
                          const SizedBox(height: 20),

                          // ── SECONDARY ACTIONS ────────────────────────
                          Row(children: [
                            _actionTile(
                              label: 'Klaim Masuk',
                              icon: Icons.inbox_outlined,
                              bg: AppColors.primaryPale,
                              fg: AppColors.primary,
                              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => IncomingClaimsScreen(user: _currentUser))),
                            ),
                            const SizedBox(width: 10),
                            _actionTile(
                              label: 'Riwayat',
                              icon: Icons.history_outlined,
                              bg: AppColors.secondaryPale,
                              fg: AppColors.secondary,
                              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DonationHistoryScreen(user: _currentUser))),
                            ),
                            const SizedBox(width: 10),
                            _actionTile(
                              label: 'SDGs',
                              icon: Icons.eco_outlined,
                              bg: const Color(0xFFE8F5E9),
                              fg: const Color(0xFF4CAF50),
                              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SdgsDashboard())),
                            ),
                          ]),
                          const SizedBox(height: 20),

                          // ── IMPACT CARD ──────────────────────────────
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(colors: [Color(0xFF3D7A4A), Color(0xFF6BAE75)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [BoxShadow(color: const Color(0xFF6BAE75).withOpacity(0.3), blurRadius: 14, offset: const Offset(0, 6))],
                            ),
                            child: Row(children: [
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(color: Colors.white.withOpacity(0.18), borderRadius: BorderRadius.circular(14)),
                                child: const Icon(Icons.eco_rounded, color: Colors.white, size: 28),
                              ),
                              const SizedBox(width: 16),
                              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                const Text('Food Waste Terselamatkan', style: TextStyle(fontFamily: 'Poppins', color: Colors.white70, fontSize: 11)),
                                Text('${(_selesai * 0.3).toStringAsFixed(1)} Kg', style: const TextStyle(fontFamily: 'Poppins', color: Colors.white, fontWeight: FontWeight.w900, fontSize: 26)),
                                const Text('Estimasi kontribusi Anda', style: TextStyle(fontFamily: 'Poppins', color: Colors.white54, fontSize: 10)),
                              ])),
                              Column(children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(20)),
                                  child: Text('${_selesai} donasi', style: const TextStyle(fontFamily: 'Poppins', color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
                                ),
                              ]),
                            ]),
                          ),
                          const SizedBox(height: 24),

                          // ── RECENT DONATIONS HEADER ──────────────────
                          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                            const Text('Donasi Terbaru', style: TextStyle(fontFamily: 'Poppins', fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
                            GestureDetector(
                              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DonationHistoryScreen(user: widget.user))),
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

                          if (_myDonations.isEmpty)
                            Container(
                              padding: const EdgeInsets.all(32), width: double.infinity,
                              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppColors.border)),
                              child: Column(children: [
                                Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: AppColors.primaryPale, shape: BoxShape.circle), child: const Icon(Icons.restaurant_menu_outlined, color: AppColors.primary, size: 36)),
                                const SizedBox(height: 12),
                                const Text('Belum ada donasi', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w700, color: AppColors.textPrimary, fontSize: 15)),
                                const SizedBox(height: 4),
                                const Text('Mulai dengan menambah donasi pertama!', style: TextStyle(fontFamily: 'Poppins', color: AppColors.subtitle, fontSize: 12), textAlign: TextAlign.center),
                              ]),
                            )
                          else
                            ..._myDonations.map(_donationCard),

                          const SizedBox(height: 80), // FAB spacing
                        ]),
                      ),
                    ),
                  ),
          ),
        ]),
      ),
    );
  }

  Widget _statCard(String label, String val, IconData icon, Color color) {
    return Expanded(child: Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white, borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withOpacity(0.15)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8)]),
      child: Column(children: [
        Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: color.withOpacity(0.1), shape: BoxShape.circle), child: Icon(icon, color: color, size: 20)),
        const SizedBox(height: 6),
        Text(val, style: TextStyle(fontFamily: 'Poppins', fontSize: 20, fontWeight: FontWeight.w800, color: color)),
        Text(label, style: const TextStyle(fontFamily: 'Poppins', fontSize: 10, color: AppColors.subtitle), textAlign: TextAlign.center),
      ])));
  }

  Widget _actionTile({required String label, required IconData icon, required Color bg, required Color fg, required VoidCallback onTap}) {
    return Expanded(child: GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: fg.withOpacity(0.2)),
          boxShadow: [BoxShadow(color: fg.withOpacity(0.06), blurRadius: 8, offset: const Offset(0, 3))],
        ),
        child: Column(children: [
          Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: fg.withOpacity(0.1), shape: BoxShape.circle), child: Icon(icon, color: fg, size: 20)),
          const SizedBox(height: 6),
          Text(label, style: TextStyle(fontFamily: 'Poppins', fontSize: 11, fontWeight: FontWeight.w700, color: fg), textAlign: TextAlign.center),
          const SizedBox(height: 2),
          const Icon(Icons.arrow_forward_ios_rounded, size: 9, color: AppColors.subtitle),
        ]),
      ),
    ));
  }

  Widget _donationCard(DonationModel d) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white, borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 3))]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Image area
        ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
          child: d.fotoUrl.isNotEmpty
              ? CachedNetworkImage(
                  imageUrl: d.fotoUrl,
                  height: 130, width: double.infinity, fit: BoxFit.cover,
                  placeholder: (c, u) => Container(height: 130, color: AppColors.primaryPale, child: const Center(child: CircularProgressIndicator(color: AppColors.primary, strokeWidth: 2))),
                  errorWidget: (c, u, e) => Container(height: 130, color: AppColors.primaryPale, child: Icon(_foodIcon(d.namaMakanan), color: AppColors.primary, size: 48)),
                )
              : Container(height: 130, color: AppColors.primaryPale, child: Icon(_foodIcon(d.namaMakanan), color: AppColors.primary, size: 52)),
        ),
        Padding(
          padding: const EdgeInsets.all(14),
          child: Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(d.namaMakanan, style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w700, fontSize: 14, color: AppColors.textPrimary), maxLines: 1, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 4),
              Row(children: [
                const Icon(Icons.restaurant_menu_outlined, size: 12, color: AppColors.subtitle),
                const SizedBox(width: 4),
                Text('${d.jumlahPorsi} porsi', style: const TextStyle(fontFamily: 'Poppins', fontSize: 11, color: AppColors.subtitle)),
                const SizedBox(width: 10),
                const Icon(Icons.location_on_outlined, size: 12, color: AppColors.subtitle),
                const SizedBox(width: 4),
                Expanded(child: Text(d.lokasi, style: const TextStyle(fontFamily: 'Poppins', fontSize: 11, color: AppColors.subtitle), maxLines: 1, overflow: TextOverflow.ellipsis)),
              ]),
            ])),
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(color: d.statusColor.withOpacity(0.12), borderRadius: BorderRadius.circular(20)),
              child: Text(d.statusLabel, style: TextStyle(fontFamily: 'Poppins', color: d.statusColor, fontSize: 11, fontWeight: FontWeight.w700)),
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
