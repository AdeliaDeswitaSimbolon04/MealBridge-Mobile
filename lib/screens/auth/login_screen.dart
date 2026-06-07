import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../config/app_colors.dart';
import '../../models/user_model.dart';
import '../../services/auth_service.dart';
import '../../widgets/app_dialogs.dart';
import '../donor/donor_home.dart';
import '../receiver/receiver_home.dart';
import '../admin/admin_dashboard.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _emailCtrl    = TextEditingController(text: 'donatur@demo.com');
  final _passwordCtrl = TextEditingController(text: 'password123');
  final _formKey      = GlobalKey<FormState>();
  bool _obscure   = true;
  bool _loading   = false;
  String? _error;

  late AnimationController _animCtrl;
  late Animation<double> _cardFade;
  late Animation<Offset> _cardSlide;
  late Animation<double> _imgScale;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100));
    _imgScale = Tween<double>(begin: 1.08, end: 1.0)
        .animate(CurvedAnimation(parent: _animCtrl, curve: const Interval(0.0, 0.6, curve: Curves.easeOut)));
    _cardFade  = Tween<double>(begin: 0.0, end: 1.0)
        .animate(CurvedAnimation(parent: _animCtrl, curve: const Interval(0.35, 1.0, curve: Curves.easeOut)));
    _cardSlide = Tween<Offset>(begin: const Offset(0, 0.25), end: Offset.zero)
        .animate(CurvedAnimation(parent: _animCtrl, curve: const Interval(0.35, 1.0, curve: Curves.easeOutCubic)));
    _animCtrl.forward();
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() { _loading = true; _error = null; });
    final result = await AuthService().login(_emailCtrl.text.trim(), _passwordCtrl.text);
    if (!mounted) return;
    if (result['success'] == true) {
      final user = UserModel.fromJson(result['user']);
      Widget dest;
      switch (user.role) {
        case 'donatur': dest = DonorHome(user: user); break;
        case 'admin':   dest = AdminDashboard(user: user); break;
        default:        dest = ReceiverHome(user: user);
      }
      // Show login success snack after navigation
      Navigator.pushAndRemoveUntil(context,
          MaterialPageRoute(builder: (_) => dest), (_) => false);
      Future.delayed(const Duration(milliseconds: 400), () {
        if (mounted) return;
        // snack shown in destination
      });
    } else {
      setState(() { _error = result['message'] ?? 'Login gagal'; _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFCF5E8), // Matches bridge.png background perfectly
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // ── HEADER LOGO ILLUSTRATION ───────────────────
                ScaleTransition(
                  scale: _imgScale,
                  child: Hero(
                    tag: 'mealbridge_logo_illustration',
                    child: Image.asset(
                      'assets/images/bridge.png',
                      height: 190,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                
                // ── SLIDING FORM CARD ──────────────────────────
                SlideTransition(
                  position: _cardSlide,
                  child: FadeTransition(
                    opacity: _cardFade,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(28),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.06),
                            blurRadius: 20,
                            offset: const Offset(0, 4),
                          )
                        ],
                      ),
                      padding: const EdgeInsets.all(24),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Selamat Datang',
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Masuk untuk melanjutkan ke MealBridge',
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 12,
                                color: AppColors.subtitle,
                              ),
                            ),
                            const SizedBox(height: 20),

                            // Email field
                            _buildField(
                              controller: _emailCtrl,
                              label: 'Email',
                              icon: Icons.email_outlined,
                              keyboard: TextInputType.emailAddress,
                              validator: (v) => v!.isEmpty ? 'Email wajib diisi' : null,
                            ),
                            const SizedBox(height: 14),

                            // Password field
                            TextFormField(
                              controller: _passwordCtrl,
                              obscureText: _obscure,
                              style: const TextStyle(fontFamily: 'Poppins'),
                              decoration: InputDecoration(
                                labelText: 'Password',
                                prefixIcon: const Icon(Icons.lock_outline, color: AppColors.primary),
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    _obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                                    color: AppColors.subtitle,
                                  ),
                                  onPressed: () => setState(() => _obscure = !_obscure),
                                ),
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.border)),
                                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.border)),
                                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.primary, width: 2)),
                                filled: true,
                                fillColor: AppColors.creamLight,
                                labelStyle: const TextStyle(fontFamily: 'Poppins', color: AppColors.subtitle),
                              ),
                              validator: (v) => v!.length < 6 ? 'Min. 6 karakter' : null,
                            ),
                            const SizedBox(height: 16),

                            // Error message
                            if (_error != null) ...[
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: AppColors.danger.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: AppColors.danger.withOpacity(0.3)),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.error_outline, color: AppColors.danger, size: 18),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        _error!,
                                        style: const TextStyle(fontFamily: 'Poppins', color: AppColors.danger, fontSize: 12),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 14),
                            ],

                            // Login button
                            SizedBox(
                              width: double.infinity,
                              height: 50,
                              child: ElevatedButton(
                                onPressed: _loading ? null : _login,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                  elevation: 2,
                                  shadowColor: AppColors.primary.withOpacity(0.3),
                                ),
                                child: _loading
                                    ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                                    : const Text('Masuk', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w700, fontSize: 15)),
                              ),
                            ),

                            const SizedBox(height: 12),

                            // Register link
                            Center(
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Text('Belum punya akun?', style: TextStyle(fontFamily: 'Poppins', color: AppColors.subtitle, fontSize: 13)),
                                  TextButton(
                                    onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RegisterScreen())),
                                    child: const Text('Daftar Sekarang', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w700, color: AppColors.secondary, fontSize: 13)),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 8),

                            // Demo accounts hint
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.primaryPale,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: AppColors.primary.withOpacity(0.15)),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: const [
                                      Icon(Icons.key_outlined, size: 15, color: AppColors.primary),
                                      const SizedBox(width: 6),
                                      Text('Akun Demo:', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w700, color: AppColors.textPrimary, fontSize: 12)),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  ...[
                                    [Icons.store_outlined, 'Donatur', 'donatur@demo.com'],
                                    [Icons.people_outline, 'Penerima', 'penerima@demo.com'],
                                    [Icons.admin_panel_settings_outlined, 'Admin', 'admin@mealbridge.com'],
                                  ].map(
                                    (e) => Padding(
                                      padding: const EdgeInsets.only(bottom: 5),
                                      child: GestureDetector(
                                        onTap: () {
                                          _emailCtrl.text = e[2] as String;
                                          _passwordCtrl.text = 'password123';
                                        },
                                        child: Row(
                                          children: [
                                            Icon(e[0] as IconData, size: 14, color: AppColors.primary),
                                            const SizedBox(width: 6),
                                            Text(e[1] as String, style: const TextStyle(fontFamily: 'Poppins', fontSize: 11, color: AppColors.textSecondary, fontWeight: FontWeight.w600)),
                                            const Text(' → ', style: TextStyle(color: AppColors.subtitle, fontSize: 11)),
                                            Expanded(
                                              child: Text(e[2] as String, style: const TextStyle(fontFamily: 'Poppins', fontSize: 11, color: AppColors.primary, fontWeight: FontWeight.w600)),
                                            ),
                                            const Icon(Icons.touch_app_outlined, size: 12, color: AppColors.primary),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  const Text('Password: password123', style: TextStyle(fontFamily: 'Poppins', fontSize: 10, color: AppColors.subtitle)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType? keyboard,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboard,
      style: const TextStyle(fontFamily: 'Poppins'),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: AppColors.primary),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.border)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.border)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.primary, width: 2)),
        filled: true,
        fillColor: AppColors.creamLight,
        labelStyle: const TextStyle(fontFamily: 'Poppins', color: AppColors.subtitle),
      ),
      validator: validator,
    );
  }
}
