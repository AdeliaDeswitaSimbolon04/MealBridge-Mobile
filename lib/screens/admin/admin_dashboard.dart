import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:cached_network_image/cached_network_image.dart';
import '../../config/api_config.dart';
import '../../config/app_colors.dart';
import '../../models/user_model.dart';
import '../../models/donation_model.dart';
import '../../models/review_model.dart';
import '../../services/auth_service.dart';
import '../../services/donation_service.dart';
import '../../services/review_service.dart';
import '../../widgets/notification_bell.dart';
import '../../widgets/app_dialogs.dart';
import '../auth/login_screen.dart';
import '../profile/profile_screen.dart';
import '../shared/sdgs_dashboard.dart';
import '../shared/donor_search_screen.dart';
import 'manage_reports.dart';
import 'statistics.dart';

import '../../services/session_manager.dart';

class AdminDashboard extends StatefulWidget {
  final UserModel user;
  const AdminDashboard({super.key, required this.user});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard>
    with SingleTickerProviderStateMixin {
  late UserModel _currentUser;
  late TabController _tabCtrl;
  StatsModel? _stats;
  List<UserModel> _users = [];
  List<DonationModel> _donations = [];
  bool _loadingStats = true;
  bool _loadingUsers = true;
  bool _loadingDonations = true;

  @override
  void initState() {
    super.initState();
    _currentUser = widget.user;
    _tabCtrl = TabController(length: 3, vsync: this);
    _loadAll();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadAll() async {
    final sessionUser = await SessionManager.getUser();
    if (sessionUser != null && mounted) {
      setState(() {
        _currentUser = sessionUser;
      });
    }
    _loadStats();
    _loadUsers();
    _loadDonations();
  }

  Future<void> _loadStats() async {
    setState(() => _loadingStats = true);
    final s = await ReviewService().getStats();
    if (mounted) setState(() { _stats = s; _loadingStats = false; });
  }

  Future<void> _loadUsers() async {
    setState(() => _loadingUsers = true);
    try {
      final res = await http.get(Uri.parse(ApiConfig.getUsers)).timeout(const Duration(seconds: 15));
      final data = jsonDecode(res.body);
      if (data['success'] == true && mounted) {
        setState(() {
          _users = List<UserModel>.from(data['data'].map((e) => UserModel.fromJson(e)));
          _loadingUsers = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadingUsers = false);
    }
  }

  Future<void> _loadDonations() async {
    setState(() => _loadingDonations = true);
    final data = await DonationService().getDonations(status: 'all');
    if (mounted) setState(() { _donations = data; _loadingDonations = false; });
  }

  Future<void> _verifyUser(UserModel u, String status) async {
    try {
      final res = await http.post(Uri.parse(ApiConfig.verifyUser), body: {'user_id': u.id.toString(), 'status': status});
      final data = jsonDecode(res.body);
      if (!mounted) return;
      showAppSnack(context,
        message: data['message'] ?? '',
        icon: data['success'] == true ? Icons.check_circle_outline : Icons.error_outline,
        color: data['success'] == true ? AppColors.success : AppColors.danger,
      );
      if (data['success'] == true) _loadUsers();
    } catch (_) {}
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
      appBar: AppBar(
        title: const Text('Admin Dashboard', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w800)),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          const NotificationBell(),
          IconButton(
            icon: _currentUser.foto.isNotEmpty
                ? CircleAvatar(radius: 14, backgroundImage: CachedNetworkImageProvider(_currentUser.fotoUrl))
                : const Icon(Icons.account_circle_outlined),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ProfileScreen(user: _currentUser))).then((_) => _loadAll()),
            tooltip: 'Profil',
          ),
          IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _loadAll, tooltip: 'Refresh'),
          IconButton(icon: const Icon(Icons.logout_rounded), onPressed: _logout, tooltip: 'Keluar'),
        ],
        bottom: TabBar(
          controller: _tabCtrl,
          indicatorColor: Colors.white,
          indicatorWeight: 3,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          labelStyle: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w700, fontSize: 12),
          unselectedLabelStyle: const TextStyle(fontFamily: 'Poppins', fontSize: 12),
          tabs: const [
            Tab(icon: Icon(Icons.bar_chart_rounded, size: 18), text: 'Statistik'),
            Tab(icon: Icon(Icons.people_outline_rounded, size: 18), text: 'Pengguna'),
            Tab(icon: Icon(Icons.volunteer_activism_outlined, size: 18), text: 'Donasi'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabCtrl,
        children: [
          _statsTab(),
          _usersTab(),
          _donationsTab(),
        ],
      ),
    );
  }

  Widget _statsTab() {
    if (_loadingStats) return const Center(child: CircularProgressIndicator(color: AppColors.primary));
    if (_stats == null) return const Center(child: Text('Gagal memuat statistik', style: TextStyle(fontFamily: 'Poppins')));
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(children: [
        // SDG banner
        GestureDetector(
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SdgsDashboard())),
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFF4CAF50), Color(0xFF81C784)], begin: Alignment.topLeft, end: Alignment.bottomRight),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [BoxShadow(color: Colors.green.withOpacity(0.2), blurRadius: 12, offset: const Offset(0, 5))],
            ),
            child: Row(children: [
              Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.public_rounded, color: Colors.white, size: 28)),
              const SizedBox(width: 14),
              const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Dashboard SDGs Lengkap', style: TextStyle(fontFamily: 'Poppins', color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14)),
                SizedBox(height: 3),
                Text('SDG 2 & SDG 12 Impact Report', style: TextStyle(fontFamily: 'Poppins', color: Colors.white70, fontSize: 11)),
              ])),
              Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), shape: BoxShape.circle), child: const Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 16)),
            ]),
          ),
        ),
        const SizedBox(height: 16),

        // Stats grid
        GridView.count(
          crossAxisCount: 2, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12, mainAxisSpacing: 12, childAspectRatio: 1.3,
          children: [
            _adminStatCard('Total Donatur', '${_stats!.totalDonatur}', Icons.store_outlined, AppColors.secondary),
            _adminStatCard('Total Penerima', '${_stats!.totalPenerima}', Icons.groups_outlined, AppColors.primary),
            _adminStatCard('Total Donasi', '${_stats!.totalDonasi}', Icons.volunteer_activism_outlined, AppColors.primary),
            _adminStatCard('Porsi Tersalurkan', '${_stats!.totalPorsiTersalurkan}', Icons.restaurant_outlined, AppColors.secondary),
            _adminStatCard('Donasi Aktif', '${_stats!.donasiAktif}', Icons.timer_outlined, const Color(0xFF64B5F6)),
            _adminStatCard('Food Waste Saved', '${_stats!.foodWasteSavedKg} Kg', Icons.eco_outlined, const Color(0xFF81C784)),
          ],
        ),
        const SizedBox(height: 16),

        // Action buttons
        Row(children: [
          Expanded(child: _adminActionBtn(
            label: 'Kelola Laporan',
            icon: Icons.description_outlined,
            color: AppColors.primary,
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ManageReportsScreen())),
          )),
          const SizedBox(width: 12),
          Expanded(child: _adminActionBtn(
            label: 'Statistik Detail',
            icon: Icons.analytics_outlined,
            color: AppColors.secondary,
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StatisticsScreen())),
          )),
        ]),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton.icon(
            icon: const Icon(Icons.search_rounded, color: Colors.white, size: 20),
            label: const Text('Cari & Cek Donatur', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.bold, fontSize: 13, color: Colors.white)),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DonorSearchScreen(currentUser: _currentUser))),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.secondary,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              elevation: 0,
            ),
          ),
        ),
      ]),
    );
  }

  Widget _usersTab() {
    if (_loadingUsers) return const Center(child: CircularProgressIndicator(color: AppColors.primary));
    return RefreshIndicator(
      onRefresh: _loadUsers,
      color: AppColors.primary,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _users.length,
        itemBuilder: (_, i) => _userCard(_users[i]),
      ),
    );
  }

  Widget _donationsTab() {
    if (_loadingDonations) return const Center(child: CircularProgressIndicator(color: AppColors.primary));
    return RefreshIndicator(
      onRefresh: _loadDonations,
      color: AppColors.primary,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _donations.length,
        itemBuilder: (_, i) {
          final d = _donations[i];
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: Colors.white, borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.border),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8, offset: const Offset(0, 2))],
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              // Photo strip
              if (d.fotoUrl.isNotEmpty)
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
                  child: CachedNetworkImage(
                    imageUrl: d.fotoUrl, height: 110, width: double.infinity, fit: BoxFit.cover,
                    placeholder: (c, u) => Container(height: 110, color: AppColors.primaryPale, child: const Center(child: CircularProgressIndicator(color: AppColors.primary, strokeWidth: 2))),
                    errorWidget: (c, u, e) => Container(height: 110, color: AppColors.primaryPale, child: Icon(_foodIcon(d.namaMakanan), color: AppColors.primary, size: 40)),
                  ),
                )
              else
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
                  child: Container(height: 110, color: AppColors.primaryPale, child: Icon(_foodIcon(d.namaMakanan), color: AppColors.primary, size: 48)),
                ),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Row(children: [
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(d.namaMakanan, style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textPrimary)),
                    const SizedBox(height: 4),
                    Row(children: [
                      const Icon(Icons.restaurant_menu_outlined, size: 12, color: AppColors.subtitle),
                      const SizedBox(width: 4),
                      Text('${d.jumlahPorsi} porsi', style: const TextStyle(fontFamily: 'Poppins', fontSize: 11, color: AppColors.subtitle)),
                      const SizedBox(width: 10),
                      const Icon(Icons.person_outline, size: 12, color: AppColors.subtitle),
                      const SizedBox(width: 4),
                      Expanded(child: Text(d.donorNama, style: const TextStyle(fontFamily: 'Poppins', fontSize: 11, color: AppColors.subtitle), overflow: TextOverflow.ellipsis)),
                    ]),
                  ])),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                    decoration: BoxDecoration(color: d.statusColor.withOpacity(0.12), borderRadius: BorderRadius.circular(20)),
                    child: Text(d.statusLabel, style: TextStyle(fontFamily: 'Poppins', color: d.statusColor, fontSize: 11, fontWeight: FontWeight.bold)),
                  ),
                ]),
              ),
            ]),
          );
        },
      ),
    );
  }

  Widget _adminStatCard(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white, borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.12)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: color.withOpacity(0.1), shape: BoxShape.circle), child: Icon(icon, color: color, size: 24)),
        const SizedBox(height: 8),
        Text(value, style: TextStyle(fontFamily: 'Poppins', fontSize: 20, fontWeight: FontWeight.bold, color: color)),
        const SizedBox(height: 2),
        Text(label, style: const TextStyle(fontFamily: 'Poppins', fontSize: 10, color: AppColors.subtitle), textAlign: TextAlign.center),
      ]),
    );
  }

  Widget _adminActionBtn({required String label, required IconData icon, required Color color, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: color.withOpacity(0.25)),
          boxShadow: [BoxShadow(color: color.withOpacity(0.07), blurRadius: 8, offset: const Offset(0, 3))],
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: color.withOpacity(0.15), shape: BoxShape.circle), child: Icon(icon, color: color, size: 22)),
          const SizedBox(height: 8),
          Text(label, style: TextStyle(color: color, fontFamily: 'Poppins', fontWeight: FontWeight.w700, fontSize: 12), textAlign: TextAlign.center),
          const SizedBox(height: 4),
          Icon(Icons.arrow_forward_ios_rounded, size: 10, color: color.withOpacity(0.6)),
        ]),
      ),
    );
  }

  Widget _userCard(UserModel u) {
    final roleColor = u.role == 'donatur' ? AppColors.secondary : u.role == 'admin' ? AppColors.primary : const Color(0xFF64B5F6);
    final isVerified = u.statusVerifikasi == 'verified';
    final roleIcon = u.role == 'donatur' ? Icons.store_outlined : u.role == 'admin' ? Icons.admin_panel_settings_outlined : Icons.people_outline;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white, borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(children: [
        Row(children: [
          // Avatar
          u.foto.isNotEmpty
              ? CircleAvatar(radius: 22, backgroundImage: CachedNetworkImageProvider(u.fotoUrl), backgroundColor: roleColor.withOpacity(0.12))
              : CircleAvatar(radius: 22, backgroundColor: roleColor.withOpacity(0.12), child: Icon(roleIcon, color: roleColor, size: 20)),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(u.nama, style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textPrimary)),
            Text(u.email, style: const TextStyle(fontFamily: 'Poppins', fontSize: 11, color: AppColors.subtitle)),
          ])),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: roleColor.withOpacity(0.12), borderRadius: BorderRadius.circular(20)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(roleIcon, color: roleColor, size: 12),
              const SizedBox(width: 4),
              Text(u.role, style: TextStyle(fontFamily: 'Poppins', color: roleColor, fontSize: 11, fontWeight: FontWeight.bold)),
            ]),
          ),
        ]),
        if (u.role != 'admin') ...[
          const SizedBox(height: 12),
          Container(height: 1, color: AppColors.border),
          const SizedBox(height: 12),
          Row(children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: isVerified ? AppColors.success.withOpacity(0.1) : AppColors.warning.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(isVerified ? Icons.verified_rounded : Icons.hourglass_empty_rounded, size: 13, color: isVerified ? AppColors.success : AppColors.warning),
                const SizedBox(width: 5),
                Text(isVerified ? 'Terverifikasi' : 'Pending', style: TextStyle(fontFamily: 'Poppins', color: isVerified ? AppColors.success : AppColors.warning, fontSize: 11, fontWeight: FontWeight.bold)),
              ]),
            ),
            const Spacer(),
            if (!isVerified)
              ElevatedButton.icon(
                onPressed: () => _verifyUser(u, 'verified'),
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.success, foregroundColor: Colors.white, minimumSize: const Size(90, 32), padding: const EdgeInsets.symmetric(horizontal: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)), elevation: 0),
                icon: const Icon(Icons.verified_outlined, size: 14),
                label: const Text('Verifikasi', style: TextStyle(fontFamily: 'Poppins', fontSize: 12, fontWeight: FontWeight.bold)),
              )
            else
              OutlinedButton.icon(
                onPressed: () => _verifyUser(u, 'rejected'),
                style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger, side: const BorderSide(color: AppColors.danger), minimumSize: const Size(80, 32), padding: const EdgeInsets.symmetric(horizontal: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                icon: const Icon(Icons.remove_circle_outline, size: 14),
                label: const Text('Cabut', style: TextStyle(fontFamily: 'Poppins', fontSize: 12, fontWeight: FontWeight.bold)),
              ),
          ]),
        ],
      ]),
    );
  }

  IconData _foodIcon(String name) {
    final n = name.toLowerCase();
    if (n.contains('nasi') || n.contains('rice')) return Icons.rice_bowl_outlined;
    if (n.contains('roti') || n.contains('bread')) return Icons.breakfast_dining_outlined;
    if (n.contains('ayam') || n.contains('chicken')) return Icons.kebab_dining_outlined;
    if (n.contains('sayur')) return Icons.eco_outlined;
    return Icons.fastfood_outlined;
  }
}
