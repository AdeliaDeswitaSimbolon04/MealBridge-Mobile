import 'package:flutter/material.dart';
import '../../config/app_colors.dart';
import '../../services/auth_service.dart';
import '../../models/user_model.dart';
import '../donor/donor_home.dart';
import '../receiver/receiver_home.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey  = GlobalKey<FormState>();
  final _namaCtrl    = TextEditingController();
  final _emailCtrl   = TextEditingController();
  final _teleponCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _alamatCtrl  = TextEditingController();

  String _role    = 'penerima';
  bool _obscure   = true;
  bool _loading   = false;

  @override
  void dispose() {
    _namaCtrl.dispose(); _emailCtrl.dispose(); _teleponCtrl.dispose();
    _passwordCtrl.dispose(); _alamatCtrl.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);

    final result = await AuthService().register(
      nama: _namaCtrl.text.trim(),
      email: _emailCtrl.text.trim(),
      telepon: _teleponCtrl.text.trim(),
      password: _passwordCtrl.text,
      role: _role,
      alamat: _alamatCtrl.text.trim(),
    );

    if (!mounted) return;
    setState(() => _loading = false);

    if (result['success'] == true) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Registrasi berhasil! Selamat datang 🎉'),
        backgroundColor: AppColors.success,
        behavior: SnackBarBehavior.floating,
      ));
      await Future.delayed(const Duration(milliseconds: 800));
      if (!mounted) return;
      final user = UserModel.fromJson(result['user']);
      Widget dest = _role == 'donatur'
          ? DonorHome(user: user)
          : ReceiverHome(user: user);
      Navigator.pushReplacement(
          context, MaterialPageRoute(builder: (_) => dest));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(result['message'] ?? 'Registrasi gagal'),
        backgroundColor: AppColors.danger,
        behavior: SnackBarBehavior.floating,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF8F5),
      appBar: AppBar(
        title: const Text('Daftar Akun'),
        backgroundColor: const Color(0xFFE8675A),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Role selector
              const Text('Saya adalah:',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
              const SizedBox(height: 10),
              Row(
                children: [
                  _roleCard('penerima', 'Penerima', Icons.groups_outlined,
                      'Organisasi / Komunitas'),
                  const SizedBox(width: 12),
                  _roleCard('donatur', 'Donatur', Icons.store_outlined,
                      'Restoran / Katering'),
                ],
              ),

              const SizedBox(height: 24),

              _field(_namaCtrl, 'Nama Lengkap / Nama Organisasi',
                  Icons.person_outline, validator: (v) {
                if (v == null || v.isEmpty) return 'Nama wajib diisi';
                return null;
              }),
              _field(_emailCtrl, 'Email', Icons.email_outlined,
                  keyboardType: TextInputType.emailAddress, validator: (v) {
                if (v == null || v.isEmpty) return 'Email wajib diisi';
                if (!v.contains('@')) return 'Format email tidak valid';
                return null;
              }),
              _field(_teleponCtrl, 'Nomor HP', Icons.phone_outlined,
                  keyboardType: TextInputType.phone, validator: (v) {
                if (v == null || v.isEmpty) return 'Nomor HP wajib diisi';
                return null;
              }),
              _field(_alamatCtrl, 'Alamat', Icons.location_on_outlined,
                  maxLines: 2, validator: (v) {
                if (v == null || v.isEmpty) return 'Alamat wajib diisi';
                return null;
              }),
              TextFormField(
                controller: _passwordCtrl,
                obscureText: _obscure,
                decoration: _dec('Password', Icons.lock_outline,
                    suffix: IconButton(
                      icon: Icon(_obscure
                          ? Icons.visibility_off
                          : Icons.visibility,
                          color: AppColors.subtitle),
                      onPressed: () =>
                          setState(() => _obscure = !_obscure),
                    )),
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Password wajib diisi';
                  if (v.length < 6)
                    return 'Password minimal 6 karakter';
                  return null;
                },
              ),

              const SizedBox(height: 32),

              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: _loading ? null : _register,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFE8675A),
                    foregroundColor: Colors.white,
                    elevation: 4,
                    shadowColor: const Color(0xFFE8675A).withOpacity(0.4),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                  ),
                  child: _loading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2.5))
                      : const Text('Daftar Sekarang',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _roleCard(
      String value, String label, IconData icon, String sub) {
    final selected = _role == value;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _role = value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: selected
                ? const Color(0xFFE8675A).withOpacity(0.1)
                : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected
                  ? const Color(0xFFE8675A)
                  : AppColors.border,
              width: selected ? 2 : 1,
            ),
          ),
          child: Column(
            children: [
              Icon(icon,
                  size: 32,
                  color: selected
                      ? const Color(0xFFE8675A)
                      : AppColors.subtitle),
              const SizedBox(height: 6),
              Text(label,
                  style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: selected
                          ? const Color(0xFFE8675A)
                          : AppColors.textPrimary)),
              Text(sub,
                  style: const TextStyle(
                      fontSize: 10, color: AppColors.subtitle),
                  textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field(
    TextEditingController ctrl,
    String label,
    IconData icon, {
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: ctrl,
        keyboardType: keyboardType,
        maxLines: maxLines,
        decoration: _dec(label, icon),
        validator: validator,
      ),
    );
  }

  InputDecoration _dec(String label, IconData icon, {Widget? suffix}) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: AppColors.subtitle),
      suffixIcon: suffix,
      filled: true,
      fillColor: Colors.white,
      border:
          OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide:
            const BorderSide(color: Color(0xFFE8675A), width: 2),
      ),
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    );
  }
}
