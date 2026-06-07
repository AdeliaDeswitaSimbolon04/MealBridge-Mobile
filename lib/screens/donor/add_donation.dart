import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../../config/app_colors.dart';
import '../../models/user_model.dart';
import '../../services/donation_service.dart';
import '../../widgets/app_dialogs.dart';

class AddDonationScreen extends StatefulWidget {
  final UserModel user;
  const AddDonationScreen({super.key, required this.user});

  @override
  State<AddDonationScreen> createState() => _AddDonationScreenState();
}

class _AddDonationScreenState extends State<AddDonationScreen> {
  final _formKey     = GlobalKey<FormState>();
  final _namaCtrl    = TextEditingController();
  final _deskCtrl    = TextEditingController();
  final _porsiCtrl   = TextEditingController();
  final _lokasiCtrl  = TextEditingController();
  final _kaloriCtrl  = TextEditingController();
  final _proteinCtrl = TextEditingController();
  final _karboCtrl   = TextEditingController();
  final _lemakCtrl   = TextEditingController();

  XFile?     _foto;
  Uint8List? _fotoBytes;
  DateTime  _jamDibuat      = DateTime.now();
  DateTime  _batasKonsumsi  = DateTime.now().add(const Duration(hours: 6));
  bool      _dimasakHariIni = false;
  bool      _wadahTertutup  = false;
  bool      _tidakBerbau    = false;
  bool      _belumExpired   = false;
  bool      _loading        = false;
  int       _skor           = 0;

  void _hitungSkor() {
    int s = 0;
    if (_dimasakHariIni) s += 25;
    if (_wadahTertutup)  s += 25;
    if (_tidakBerbau)    s += 25;
    if (_belumExpired)   s += 25;
    setState(() => _skor = s);
  }

  Color get _warnaSkor {
    if (_skor >= 75) return AppColors.primary;
    if (_skor >= 50) return AppColors.secondary;
    return AppColors.danger;
  }

  String get _statusSkor {
    if (_skor >= 75) return '✅ Layak Didonasikan';
    if (_skor >= 50) return '⚠️ Perlu Pemeriksaan';
    return '❌ Tidak Direkomendasikan';
  }

  Future<void> _pickImage() async {
    final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery, imageQuality: 80);
    if (picked != null) {
      final bytes = await picked.readAsBytes();
      setState(() {
        _foto = picked;
        _fotoBytes = bytes;
      });
    }
  }

  Future<void> _pickJam(bool isBatas) async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: now.subtract(const Duration(days: 1)),
      lastDate: now.add(const Duration(days: 7)),
      builder: (c, child) => Theme(
        data: Theme.of(c).copyWith(
          colorScheme: const ColorScheme.light(primary: AppColors.secondary),
        ),
        child: child!,
      ),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
      builder: (c, child) => Theme(
        data: Theme.of(c).copyWith(
          colorScheme: const ColorScheme.light(primary: AppColors.secondary),
        ),
        child: child!,
      ),
    );
    if (time == null) return;
    final dt = DateTime(
        date.year, date.month, date.day, time.hour, time.minute);
    setState(() {
      if (isBatas) _batasKonsumsi = dt; else _jamDibuat = dt;
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_skor < 50) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: const Text('Skor kelayakan terlalu rendah. Periksa kembali kondisi makanan.', style: TextStyle(fontFamily: 'Poppins')),
        backgroundColor: AppColors.danger,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ));
      return;
    }

    setState(() => _loading = true);
    final fmt = DateFormat('yyyy-MM-dd HH:mm:ss');

    final result = await DonationService().addDonation(
      donorId: widget.user.id.toString(),
      namaMakanan: _namaCtrl.text.trim(),
      deskripsi: _deskCtrl.text.trim(),
      jumlahPorsi: int.tryParse(_porsiCtrl.text) ?? 0,
      lokasi: _lokasiCtrl.text.trim(),
      jamDibuat: fmt.format(_jamDibuat),
      batasKonsumsi: fmt.format(_batasKonsumsi),
      kalori: int.tryParse(_kaloriCtrl.text) ?? 0,
      protein: double.tryParse(_proteinCtrl.text) ?? 0,
      karbohidrat: double.tryParse(_karboCtrl.text) ?? 0,
      lemak: double.tryParse(_lemakCtrl.text) ?? 0,
      skorKelayakan: _skor,
      fotoBytes: _fotoBytes,
      fotoName: _foto?.name,
    );

    if (!mounted) return;
    setState(() => _loading = false);

    if (result['success'] == true) {
      await showSuccessDialog(
        context,
        title: 'Donasi Berhasil Dikirim!',
        message: 'Terima kasih! Donasi Anda kini tersedia untuk ditemukan oleh penerima di sekitar Anda.',
        icon: Icons.volunteer_activism_rounded,
      );
      if (mounted) Navigator.pop(context, true);
    } else {
      showAppSnack(context,
        message: result['message'] ?? 'Gagal menambah donasi',
        icon: Icons.error_outline,
        color: AppColors.danger,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat('dd MMM yyyy, HH:mm');
    return Scaffold(
      backgroundColor: AppColors.scaffold,
      appBar: AppBar(
        title: const Text('Tambah Donasi', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w800)),
        backgroundColor: AppColors.secondary,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Foto picker
              GestureDetector(
                onTap: _fotoBytes == null ? _pickImage : null,
                child: Container(
                  height: 200,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                        color: AppColors.secondary.withOpacity(0.4),
                        style: BorderStyle.solid),
                    boxShadow: [
                      BoxShadow(color: AppColors.secondary.withOpacity(0.1), blurRadius: 10, offset: const Offset(0, 4))
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(23),
                    child: _fotoBytes != null
                        ? Stack(
                            fit: StackFit.expand,
                            children: [
                              Image.memory(
                                _fotoBytes!,
                                fit: BoxFit.cover,
                              ),
                              Positioned(
                                bottom: 0,
                                left: 0,
                                right: 0,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.bottomCenter,
                                      end: Alignment.topCenter,
                                      colors: [
                                        Colors.black.withOpacity(0.6),
                                        Colors.transparent,
                                      ],
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      const Text(
                                        'Foto berhasil diunggah',
                                        style: TextStyle(
                                          fontFamily: 'Poppins',
                                          color: Colors.white,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      Row(
                                        children: [
                                          GestureDetector(
                                            onTap: _pickImage,
                                            child: Container(
                                              padding: const EdgeInsets.all(6),
                                              decoration: const BoxDecoration(
                                                color: Colors.white24,
                                                shape: BoxShape.circle,
                                              ),
                                              child: const Icon(Icons.edit, color: Colors.white, size: 16),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          GestureDetector(
                                            onTap: () {
                                              setState(() {
                                                _foto = null;
                                                _fotoBytes = null;
                                              });
                                            },
                                            child: Container(
                                              padding: const EdgeInsets.all(6),
                                              decoration: const BoxDecoration(
                                                color: Colors.redAccent,
                                                shape: BoxShape.circle,
                                              ),
                                              child: const Icon(Icons.delete, color: Colors.white, size: 16),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          )
                        : Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: AppColors.secondaryPale,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.add_a_photo,
                                    size: 40, color: AppColors.secondary),
                              ),
                              const SizedBox(height: 12),
                              const Text('Tap untuk upload foto makanan',
                                  style: TextStyle(fontFamily: 'Poppins', color: AppColors.subtitle, fontSize: 13)),
                            ],
                          ),
                  ),
                ),
              ),

              const SizedBox(height: 24),
              _sectionTitle('Informasi Makanan', Icons.fastfood_outlined),
              _field(_namaCtrl, 'Nama Makanan', Icons.fastfood_rounded, required: true),
              _field(_deskCtrl, 'Deskripsi', Icons.description_outlined,
                  maxLines: 3),
              _field(_porsiCtrl, 'Jumlah Porsi', Icons.people_outline_rounded,
                  keyboardType: TextInputType.number, required: true),
              _field(_lokasiCtrl, 'Lokasi Penjemputan', Icons.location_on_outlined,
                  required: true),

              const SizedBox(height: 8),
              // Jam dibuat
              _dateCard('Jam Dibuat', fmt.format(_jamDibuat),
                  () => _pickJam(false), Icons.schedule_outlined),
              const SizedBox(height: 12),
              _dateCard('Batas Konsumsi', fmt.format(_batasKonsumsi),
                  () => _pickJam(true), Icons.timer_outlined),

              const SizedBox(height: 28),
              _sectionTitle('Informasi Nutrisi (Opsional)', Icons.local_dining_outlined),
              Row(children: [
                Expanded(child: _field(_kaloriCtrl, 'Kalori (kkal)',
                    Icons.local_fire_department_rounded,
                    keyboardType: TextInputType.number)),
                const SizedBox(width: 12),
                Expanded(child: _field(_proteinCtrl, 'Protein (g)',
                    Icons.fitness_center_rounded,
                    keyboardType: TextInputType.number)),
              ]),
              Row(children: [
                Expanded(child: _field(_karboCtrl, 'Karbohidrat (g)',
                    Icons.grain_rounded, keyboardType: TextInputType.number)),
                const SizedBox(width: 12),
                Expanded(child: _field(_lemakCtrl, 'Lemak (g)',
                    Icons.water_drop_rounded, keyboardType: TextInputType.number)),
              ]),

              const SizedBox(height: 28),
              _sectionTitle('Pemeriksaan Keamanan Pangan', Icons.health_and_safety_outlined),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.border),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 8, offset: const Offset(0, 2))
                  ],
                ),
                child: Column(
                  children: [
                    _checkItem('Dimasak Hari Ini', _dimasakHariIni, (v) {
                      setState(() => _dimasakHariIni = v!);
                      _hitungSkor();
                    }),
                    const Divider(height: 1, color: AppColors.border),
                    _checkItem('Wadah Tertutup Rapat', _wadahTertutup, (v) {
                      setState(() => _wadahTertutup = v!);
                      _hitungSkor();
                    }),
                    const Divider(height: 1, color: AppColors.border),
                    _checkItem('Tidak Berbau / Tidak Basi', _tidakBerbau, (v) {
                      setState(() => _tidakBerbau = v!);
                      _hitungSkor();
                    }),
                    const Divider(height: 1, color: AppColors.border),
                    _checkItem('Belum Melewati Tanggal Kedaluwarsa',
                        _belumExpired, (v) {
                      setState(() => _belumExpired = v!);
                      _hitungSkor();
                    }),
                  ],
                ),
              ),

              const SizedBox(height: 24),
              // Skor kelayakan
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: _warnaSkor.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: _warnaSkor.withOpacity(0.3)),
                ),
                child: Column(children: [
                  Text('Skor Kelayakan',
                      style: TextStyle(fontFamily: 'Poppins', color: _warnaSkor, fontSize: 13, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text('$_skor%',
                      style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 56,
                          fontWeight: FontWeight.w900,
                          color: _warnaSkor,
                          height: 1.1)),
                  const SizedBox(height: 4),
                  Text(_statusSkor,
                      style: TextStyle(
                          fontFamily: 'Poppins',
                          color: _warnaSkor, 
                          fontWeight: FontWeight.w700,
                          fontSize: 14)),
                ]),
              ),

              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: _loading ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.secondary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                    elevation: 4,
                    shadowColor: AppColors.secondary.withOpacity(0.4),
                  ),
                  child: _loading
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 3))
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: const [
                            Icon(Icons.send_rounded),
                            SizedBox(width: 8),
                            Text('Kirim Donasi',
                                style: TextStyle(
                                    fontFamily: 'Poppins',
                                    fontSize: 16, 
                                    fontWeight: FontWeight.bold)),
                          ],
                        ),
                ),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionTitle(String t, IconData icon) => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Row(children: [
          Container(padding: const EdgeInsets.all(7), decoration: BoxDecoration(color: AppColors.secondaryPale, borderRadius: BorderRadius.circular(10)), child: Icon(icon, size: 18, color: AppColors.secondary)),
          const SizedBox(width: 10),
          Text(t, style: const TextStyle(fontFamily: 'Poppins', fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
        ]),
      );

  Widget _dateCard(String label, String value, VoidCallback onTap, IconData icon) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 8, offset: const Offset(0, 2))],
        ),
        child: Row(children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: AppColors.secondaryPale, borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, size: 20, color: AppColors.secondary),
          ),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: const TextStyle(fontFamily: 'Poppins', fontSize: 11, color: AppColors.subtitle)),
            const SizedBox(height: 2),
            Text(value, style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w700, color: AppColors.textPrimary, fontSize: 14)),
          ])),
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(color: AppColors.secondaryPale, borderRadius: BorderRadius.circular(8)),
            child: const Icon(Icons.edit_calendar_outlined, color: AppColors.secondary, size: 16),
          ),
        ]),
      ),
    );
  }

  Widget _checkItem(
      String label, bool value, void Function(bool?) onChanged) {
    return CheckboxListTile(
      title: Text(label, style: const TextStyle(fontFamily: 'Poppins', fontSize: 13, color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
      value: value,
      onChanged: onChanged,
      activeColor: AppColors.secondary,
      checkColor: Colors.white,
      controlAffinity: ListTileControlAffinity.leading,
      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      dense: true,
    );
  }

  Widget _field(
    TextEditingController ctrl,
    String label,
    IconData icon, {
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
    bool required = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: ctrl,
        keyboardType: keyboardType,
        maxLines: maxLines,
        style: const TextStyle(fontFamily: 'Poppins', fontSize: 14),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(fontFamily: 'Poppins', color: AppColors.subtitle, fontSize: 14),
          prefixIcon: Icon(icon, color: AppColors.secondary, size: 22),
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: AppColors.border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide:
                const BorderSide(color: AppColors.secondary, width: 2),
          ),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        ),
        validator: required
            ? (v) => (v == null || v.isEmpty) ? '$label wajib diisi' : null
            : null,
      ),
    );
  }
}
