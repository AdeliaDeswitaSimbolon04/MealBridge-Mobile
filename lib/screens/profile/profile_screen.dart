import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../config/api_config.dart';
import '../../config/app_colors.dart';
import '../../models/user_model.dart';
import '../../models/review_model.dart';
import '../../services/auth_service.dart';
import '../../services/review_service.dart';
import '../../widgets/app_dialogs.dart';
import '../auth/login_screen.dart';

class ProfileScreen extends StatefulWidget {
  final UserModel user;
  const ProfileScreen({super.key, required this.user});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late UserModel _user;
  StatsModel? _stats;
  bool _loadingStats = true;
  bool _saving = false;
  bool _uploadingAvatar = false;
  int _cacheBuster = DateTime.now().millisecondsSinceEpoch;

  @override
  void initState() {
    super.initState();
    _user = widget.user;
    _loadStats();
  }

  Future<void> _loadStats() async {
    final s = await ReviewService().getStats();
    if (mounted) {
      setState(() {
        _stats = s;
        _loadingStats = false;
      });
    }
  }

  Future<void> _pickAvatar() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (picked != null) {
      final bytes = await picked.readAsBytes();
      await _uploadAvatar(bytes, picked.name);
    }
  }

  Future<void> _uploadAvatar(Uint8List bytes, String fileName) async {
    setState(() => _uploadingAvatar = true);
    final result = await AuthService().updateProfile(
      userId: _user.id,
      nama: _user.nama,
      email: _user.email,
      telepon: _user.telepon,
      alamat: _user.alamat,
      fotoBytes: bytes,
      fotoName: fileName,
    );
    if (mounted) setState(() => _uploadingAvatar = false);

    if (result['success'] == true && result['user'] != null) {
      setState(() {
        _user = UserModel.fromJson(result['user']);
        _cacheBuster = DateTime.now().millisecondsSinceEpoch;
      });
      showAppSnack(context, message: 'Foto profil berhasil diperbarui!', icon: Icons.check_circle_outline);
    } else {
      showAppSnack(
        context,
        message: result['message'] ?? 'Gagal mengunggah foto profil',
        icon: Icons.error_outline,
        color: AppColors.danger,
      );
    }
  }

  Future<void> _updateField(String fieldKey, String value, {String? password}) async {
    setState(() => _saving = true);
    final result = await AuthService().updateProfile(
      userId: _user.id,
      nama: fieldKey == 'nama' ? value : _user.nama,
      email: fieldKey == 'email' ? value : _user.email,
      telepon: fieldKey == 'telepon' ? value : _user.telepon,
      alamat: fieldKey == 'alamat' ? value : _user.alamat,
      password: password,
    );
    if (mounted) setState(() => _saving = false);

    if (result['success'] == true && result['user'] != null) {
      setState(() {
        _user = UserModel.fromJson(result['user']);
        _cacheBuster = DateTime.now().millisecondsSinceEpoch;
      });
      showAppSnack(context, message: 'Profil berhasil diperbarui!', icon: Icons.check_circle_outline);
    } else {
      showAppSnack(
        context,
        message: result['message'] ?? 'Gagal memperbarui profil',
        icon: Icons.error_outline,
        color: AppColors.danger,
      );
    }
  }

  void _logout() async {
    final confirm = await showLogoutConfirm(context);
    if (!confirm || !mounted) return;
    await AuthService().logout();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const LoginScreen()), (_) => false);
  }

  Color get _roleColor {
    switch (_user.role) {
      case 'donatur': return AppColors.secondary;
      case 'admin':   return AppColors.primary;
      default:        return const Color(0xFF64B5A0);
    }
  }

  String get _roleLabel {
    switch (_user.role) {
      case 'donatur': return 'Donatur';
      case 'admin':   return 'Admin';
      default:        return 'Penerima';
    }
  }

  IconData get _roleIcon {
    switch (_user.role) {
      case 'donatur': return Icons.store_outlined;
      case 'admin':   return Icons.admin_panel_settings_outlined;
      default:        return Icons.people_outline;
    }
  }

  String get _fotoUrl {
    if (_user.foto.isEmpty) return '';
    return '${_user.fotoUrl}?t=$_cacheBuster';
  }

  Future<void> _showEditFieldSheet({
    required String title,
    required String fieldKey,
    required String initialValue,
    IconData icon = Icons.edit,
    bool isPassword = false,
    TextInputType? keyboard,
  }) async {
    final controller = TextEditingController(text: isPassword ? '' : initialValue);
    final controllerConf = TextEditingController();
    bool obscure = true;
    bool obscureConf = true;
    final formKey = GlobalKey<FormState>();

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              padding: EdgeInsets.only(
                left: 24,
                right: 24,
                top: 24,
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(color: _roleColor.withOpacity(0.1), shape: BoxShape.circle),
                          child: Icon(icon, color: _roleColor, size: 20),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'Ubah $title',
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    if (!isPassword)
                      TextFormField(
                        controller: controller,
                        keyboardType: keyboard,
                        maxLines: fieldKey == 'alamat' ? 2 : 1,
                        style: const TextStyle(fontFamily: 'Poppins', fontSize: 14),
                        decoration: InputDecoration(
                          labelText: title,
                          labelStyle: const TextStyle(fontFamily: 'Poppins', color: AppColors.subtitle, fontSize: 13),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.border)),
                          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: _roleColor, width: 2)),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        ),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) return '$title wajib diisi';
                          if (fieldKey == 'email' && !v.contains('@')) return 'Format email tidak valid';
                          return null;
                        },
                      )
                    else ...[
                      TextFormField(
                        controller: controller,
                        obscureText: obscure,
                        style: const TextStyle(fontFamily: 'Poppins', fontSize: 14),
                        decoration: InputDecoration(
                          labelText: 'Password Baru',
                          labelStyle: const TextStyle(fontFamily: 'Poppins', color: AppColors.subtitle, fontSize: 13),
                          suffixIcon: IconButton(
                            icon: Icon(obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: AppColors.subtitle, size: 20),
                            onPressed: () => setModalState(() => obscure = !obscure),
                          ),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.border)),
                          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: _roleColor, width: 2)),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        ),
                        validator: (v) {
                          if (v == null || v.isEmpty) return 'Password baru wajib diisi';
                          if (v.length < 6) return 'Password minimal 6 karakter';
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: controllerConf,
                        obscureText: obscureConf,
                        style: const TextStyle(fontFamily: 'Poppins', fontSize: 14),
                        decoration: InputDecoration(
                          labelText: 'Konfirmasi Password Baru',
                          labelStyle: const TextStyle(fontFamily: 'Poppins', color: AppColors.subtitle, fontSize: 13),
                          suffixIcon: IconButton(
                            icon: Icon(obscureConf ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: AppColors.subtitle, size: 20),
                            onPressed: () => setModalState(() => obscureConf = !obscureConf),
                          ),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.border)),
                          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: _roleColor, width: 2)),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        ),
                        validator: (v) {
                          if (v != controller.text) return 'Konfirmasi password tidak cocok';
                          return null;
                        },
                      ),
                    ],
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        onPressed: () {
                          if (!formKey.currentState!.validate()) return;
                          Navigator.pop(context);
                          if (isPassword) {
                            _updateField('password', '', password: controller.text);
                          } else {
                            _updateField(fieldKey, controller.text.trim());
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _roleColor,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          elevation: 0,
                        ),
                        child: const Text('Simpan Perubahan', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffold,
      body: CustomScrollView(
        slivers: [
          // ── HEADER ─────────────────────────────────────────────
          SliverAppBar(
            expandedHeight: 240,
            pinned: true,
            backgroundColor: _roleColor,
            foregroundColor: Colors.white,
            actions: [
              IconButton(icon: const Icon(Icons.logout_rounded), onPressed: _logout, tooltip: 'Keluar'),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [_roleColor, _roleColor.withOpacity(0.75)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SizedBox(height: 50),
                    GestureDetector(
                      onTap: _uploadingAvatar ? null : _pickAvatar,
                      child: Stack(
                        children: [
                          CircleAvatar(
                            radius: 46,
                            backgroundColor: Colors.white,
                            child: _uploadingAvatar
                                ? SizedBox(
                                    width: 30,
                                    height: 30,
                                    child: CircularProgressIndicator(color: _roleColor, strokeWidth: 3),
                                  )
                                : _fotoUrl.isNotEmpty
                                    ? ClipOval(
                                        child: CachedNetworkImage(
                                          imageUrl: _fotoUrl,
                                          width: 92,
                                          height: 92,
                                          fit: BoxFit.cover,
                                          placeholder: (c, u) => SizedBox(
                                            width: 30,
                                            height: 30,
                                            child: CircularProgressIndicator(color: _roleColor, strokeWidth: 2),
                                          ),
                                          errorWidget: (c, u, e) => Icon(_roleIcon, size: 48, color: _roleColor),
                                        ),
                                      )
                                    : Icon(_roleIcon, size: 48, color: _roleColor),
                          ),
                          Positioned(
                            right: 0,
                            bottom: 0,
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 6)],
                              ),
                              child: Icon(Icons.camera_alt_rounded, size: 16, color: _roleColor),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(_user.nama, style: const TextStyle(fontFamily: 'Poppins', color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                      decoration: BoxDecoration(color: Colors.white.withOpacity(0.22), borderRadius: BorderRadius.circular(20)),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(_roleIcon, color: Colors.white, size: 13),
                          const SizedBox(width: 5),
                          Text(_roleLabel, style: const TextStyle(fontFamily: 'Poppins', color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _infoCard(),
                  const SizedBox(height: 20),
                  if (!_loadingStats && _stats != null) ...[
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Statistik Platform',
                        style: TextStyle(fontFamily: 'Poppins', fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                      ),
                    ),
                    const SizedBox(height: 12),
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 1.45,
                      children: [
                        _statsCard('Total Donatur', '${_stats!.totalDonatur}', Icons.store_outlined, AppColors.secondary),
                        _statsCard('Total Penerima', '${_stats!.totalPenerima}', Icons.groups_outlined, AppColors.primary),
                        _statsCard('Total Donasi', '${_stats!.totalDonasi}', Icons.volunteer_activism_outlined, AppColors.primary),
                        _statsCard('Porsi Tersalurkan', '${_stats!.totalPorsiTersalurkan}', Icons.restaurant_outlined, AppColors.secondary),
                      ],
                    ),
                    const SizedBox(height: 20),
                  ],
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.star_rate_rounded, color: Colors.white),
                      label: const Text('Lihat Ulasan & Rating', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.bold, fontSize: 14, color: Colors.white)),
                      onPressed: _showReviewsSheet,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _roleColor,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.logout_rounded),
                      label: const Text('Keluar dari Akun', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.bold, fontSize: 14)),
                      onPressed: _logout,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.danger,
                        side: const BorderSide(color: AppColors.danger),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 8)],
      ),
      child: Column(
        children: [
          _infoRow(
            Icons.person_outline,
            'Nama Lengkap',
            _user.nama,
            onTap: () => _showEditFieldSheet(
              title: 'Nama Lengkap',
              fieldKey: 'nama',
              initialValue: _user.nama,
              icon: Icons.person_outline,
            ),
          ),
          const Divider(height: 20, color: AppColors.border),
          _infoRow(
            Icons.email_outlined,
            'Email',
            _user.email,
            onTap: () => _showEditFieldSheet(
              title: 'Email',
              fieldKey: 'email',
              initialValue: _user.email,
              icon: Icons.email_outlined,
              keyboard: TextInputType.emailAddress,
            ),
          ),
          const Divider(height: 20, color: AppColors.border),
          _infoRow(
            Icons.phone_outlined,
            'Telepon',
            _user.telepon.isEmpty ? '-' : _user.telepon,
            onTap: () => _showEditFieldSheet(
              title: 'No. Telepon',
              fieldKey: 'telepon',
              initialValue: _user.telepon,
              icon: Icons.phone_outlined,
              keyboard: TextInputType.phone,
            ),
          ),
          const Divider(height: 20, color: AppColors.border),
          _infoRow(
            Icons.location_on_outlined,
            'Alamat',
            _user.alamat.isEmpty ? '-' : _user.alamat,
            onTap: () => _showEditFieldSheet(
              title: 'Alamat',
              fieldKey: 'alamat',
              initialValue: _user.alamat,
              icon: Icons.location_on_outlined,
            ),
          ),
          const Divider(height: 20, color: AppColors.border),
          _infoRow(
            Icons.lock_outline_rounded,
            'Password',
            '••••••••',
            onTap: () => _showEditFieldSheet(
              title: 'Password',
              fieldKey: 'password',
              initialValue: '',
              icon: Icons.lock_outline_rounded,
              isPassword: true,
            ),
          ),
          const Divider(height: 20, color: AppColors.border),
          _infoRow(
            Icons.verified_outlined,
            'Status Verifikasi',
            _user.statusVerifikasi == 'verified' ? 'Terverifikasi' : 'Menunggu Verifikasi',
            valueColor: _user.statusVerifikasi == 'verified' ? AppColors.success : AppColors.warning,
          ),
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value, {Color? valueColor, VoidCallback? onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: _roleColor.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
              child: Icon(icon, size: 18, color: _roleColor),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: const TextStyle(fontFamily: 'Poppins', color: AppColors.subtitle, fontSize: 11)),
                  Text(value, style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w700, fontSize: 14, color: valueColor ?? AppColors.textPrimary)),
                ],
              ),
            ),
            if (onTap != null)
              Icon(Icons.edit_outlined, size: 16, color: AppColors.subtitle.withOpacity(0.7)),
          ],
        ),
      ),
    );
  }

  Widget _statsCard(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 8)],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: color.withOpacity(0.1), shape: BoxShape.circle), child: Icon(icon, color: color, size: 22)),
          const SizedBox(height: 6),
          Text(value, style: TextStyle(fontFamily: 'Poppins', fontSize: 20, fontWeight: FontWeight.bold, color: color)),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(fontFamily: 'Poppins', fontSize: 10, color: AppColors.subtitle), textAlign: TextAlign.center),
        ],
      ),
    );
  }

  void _showReviewsSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return _ProfileReviewsSheet(userId: _user.id, role: _user.role);
      },
    );
  }
}

class _ProfileReviewsSheet extends StatefulWidget {
  final int userId;
  final String role;
  const _ProfileReviewsSheet({required this.userId, required this.role});

  @override
  State<_ProfileReviewsSheet> createState() => _ProfileReviewsSheetState();
}

class _ProfileReviewsSheetState extends State<_ProfileReviewsSheet> {
  bool _loading = true;
  List<Map<String, dynamic>> _reviews = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await ReviewService().getReviews(userId: widget.userId, role: widget.role);
    if (mounted) {
      setState(() {
        _reviews = list;
        _loading = false;
      });
    }
  }

  double get _avgRating {
    if (_reviews.isEmpty) return 0.0;
    final total = _reviews.fold<int>(0, (sum, item) => sum + (int.tryParse(item['rating'].toString()) ?? 0));
    return total / _reviews.length;
  }

  @override
  Widget build(BuildContext context) {
    final themeColor = widget.role == 'donatur'
        ? AppColors.secondary
        : widget.role == 'admin'
            ? AppColors.primary
            : const Color(0xFF64B5A0);

    return Container(
      height: MediaQuery.of(context).size.height * 0.82,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        children: [
          // Drag handle
          Container(
            margin: const EdgeInsets.only(top: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.border,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: themeColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(Icons.star_rate_rounded, color: themeColor, size: 22),
                ),
                const SizedBox(width: 12),
                Text(
                  widget.role == 'admin'
                      ? 'Semua Ulasan & Rating'
                      : widget.role == 'donatur'
                          ? 'Ulasan Donasi Saya'
                          : 'Riwayat Ulasan Saya',
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close_rounded, color: AppColors.subtitle),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.border),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                : _reviews.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(color: themeColor.withOpacity(0.08), shape: BoxShape.circle),
                              child: Icon(Icons.star_outline_rounded, size: 40, color: themeColor),
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'Belum ada ulasan',
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              widget.role == 'donatur'
                                  ? 'Ulasan dari penerima akan muncul di sini'
                                  : widget.role == 'admin'
                                      ? 'Belum ada ulasan dari pengguna'
                                      : 'Ulasan yang Anda kirim akan muncul di sini',
                              style: const TextStyle(
                                fontFamily: 'Poppins',
                                color: AppColors.subtitle,
                                fontSize: 12,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      )
                    : Column(
                        children: [
                          // Average rating summary card
                          Container(
                            margin: const EdgeInsets.all(16),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [themeColor.withOpacity(0.08), themeColor.withOpacity(0.02)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: themeColor.withOpacity(0.15)),
                            ),
                            child: Row(
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Rata-rata Rating',
                                      style: TextStyle(
                                        fontFamily: 'Poppins',
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Row(
                                      children: [
                                        Text(
                                          _avgRating.toStringAsFixed(1),
                                          style: TextStyle(
                                            fontFamily: 'Poppins',
                                            fontSize: 32,
                                            fontWeight: FontWeight.w900,
                                            color: themeColor,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: List.generate(5, (index) {
                                                return Icon(
                                                  index < _avgRating.round()
                                                      ? Icons.star_rounded
                                                      : Icons.star_border_rounded,
                                                  color: Colors.amber,
                                                  size: 16,
                                                );
                                              }),
                                            ),
                                            Text(
                                              'dari ${_reviews.length} ulasan',
                                              style: const TextStyle(
                                                fontFamily: 'Poppins',
                                                fontSize: 10,
                                                color: AppColors.subtitle,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          Expanded(
                            child: ListView.builder(
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              itemCount: _reviews.length,
                              itemBuilder: (context, index) {
                                final rev = _reviews[index];
                                final rating = int.tryParse(rev['rating'].toString()) ?? 5;
                                final comment = rev['komentar'] ?? '';
                                final dateStr = rev['created_at'] ?? '';
                                final foodName = rev['nama_makanan'] ?? '';
                                
                                String titleText = '';
                                String subText = '';
                                String? avatarUrl;

                                if (widget.role == 'penerima') {
                                  titleText = 'Donasi: $foodName';
                                  subText = 'Donatur: ${rev['donatur_name']}';
                                  if (rev['donatur_avatar'] != null && rev['donatur_avatar'].toString().isNotEmpty) {
                                    avatarUrl = '${ApiConfig.baseUrl}/${rev['donatur_avatar']}';
                                  }
                                } else {
                                  titleText = rev['reviewer_name'] ?? 'Penerima';
                                  subText = 'Makanan: $foodName';
                                  if (rev['reviewer_avatar'] != null && rev['reviewer_avatar'].toString().isNotEmpty) {
                                    avatarUrl = '${ApiConfig.baseUrl}/${rev['reviewer_avatar']}';
                                  }
                                }

                                return Container(
                                  margin: const EdgeInsets.only(bottom: 12),
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(color: AppColors.border),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.01),
                                        blurRadius: 6,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          CircleAvatar(
                                            radius: 18,
                                            backgroundColor: themeColor.withOpacity(0.1),
                                            backgroundImage: avatarUrl != null
                                                ? CachedNetworkImageProvider(avatarUrl)
                                                : null,
                                            child: avatarUrl == null
                                                ? Icon(Icons.person, size: 18, color: themeColor)
                                                : null,
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  titleText,
                                                  style: const TextStyle(
                                                    fontFamily: 'Poppins',
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 13,
                                                    color: AppColors.textPrimary,
                                                  ),
                                                ),
                                                Text(
                                                  subText,
                                                  style: const TextStyle(
                                                    fontFamily: 'Poppins',
                                                    fontSize: 10,
                                                    color: AppColors.subtitle,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          Row(
                                            children: List.generate(5, (i) {
                                              return Icon(
                                                i < rating ? Icons.star_rounded : Icons.star_border_rounded,
                                                color: Colors.amber,
                                                size: 14,
                                              );
                                            }),
                                          ),
                                        ],
                                      ),
                                      if (comment.isNotEmpty) ...[
                                        const SizedBox(height: 10),
                                        Container(
                                          width: double.infinity,
                                          padding: const EdgeInsets.all(10),
                                          decoration: BoxDecoration(
                                            color: AppColors.scaffold,
                                            borderRadius: BorderRadius.circular(10),
                                          ),
                                          child: Text(
                                            '"$comment"',
                                            style: const TextStyle(
                                              fontFamily: 'Poppins',
                                              fontSize: 12,
                                              fontStyle: FontStyle.italic,
                                              color: AppColors.textPrimary,
                                            ),
                                          ),
                                        ),
                                      ],
                                      const SizedBox(height: 8),
                                      Align(
                                        alignment: Alignment.bottomRight,
                                        child: Text(
                                          dateStr,
                                          style: const TextStyle(
                                            fontFamily: 'Poppins',
                                            fontSize: 9,
                                            color: AppColors.subtitle,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
          ),
        ],
      ),
    );
  }
}
