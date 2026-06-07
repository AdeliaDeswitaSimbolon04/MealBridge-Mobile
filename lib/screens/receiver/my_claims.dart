import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../config/app_colors.dart';
import '../../models/user_model.dart';
import '../../models/claim_model.dart';
import '../../services/claim_service.dart';
import 'submit_review.dart';

class MyClaimsScreen extends StatefulWidget {
  final UserModel user;
  const MyClaimsScreen({super.key, required this.user});

  @override
  State<MyClaimsScreen> createState() => _MyClaimsScreenState();
}

class _MyClaimsScreenState extends State<MyClaimsScreen> {
  List<ClaimModel> _claims = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final data = await ClaimService()
        .getClaims(receiverId: widget.user.id.toString());
    if (mounted) setState(() { _claims = data; _loading = false; });
  }

  Future<void> _completeClaim(ClaimModel claim) async {
    final sourceConfirm = await showDialog<ImageSource>(
      context: context,
      builder: (c) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Bukti Penyerahan', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.bold)),
        content: const Text('Pilih sumber foto bukti penyerahan makanan kepada yang membutuhkan:', style: TextStyle(fontFamily: 'Poppins', fontSize: 13)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, ImageSource.gallery),
            child: const Text('Galeri', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.bold, color: Color(0xFF4CAF50))),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, ImageSource.camera),
            child: const Text('Kamera', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.bold, color: Color(0xFF4CAF50))),
          ),
        ],
      ),
    );

    if (sourceConfirm == null) return;
    final picked = await ImagePicker().pickImage(source: sourceConfirm, imageQuality: 80);
    if (picked != null) {
      _uploadProof(claim, picked);
    }
  }

  Future<void> _uploadProof(ClaimModel claim, XFile file) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator(color: Color(0xFF4CAF50))),
    );
    
    try {
      final bytes = await file.readAsBytes();
      final result = await ClaimService().completeClaim(
        claimId: claim.id,
        fotoBytes: bytes,
        fotoName: file.name,
      );
      if (mounted) Navigator.pop(context); // Close loading indicator
      
      if (result['success'] == true) {
        if (!mounted) return;
        showDialog(
          context: context,
          builder: (c) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: const Text('Selesai!', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.bold)),
            content: const Text('Bukti penyerahan berhasil diunggah. Donasi ini resmi selesai!', style: TextStyle(fontFamily: 'Poppins', fontSize: 13)),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(c);
                  _load().then((_) {
                    if (!mounted) return;
                    final updatedClaim = _claims.firstWhere((element) => element.id == claim.id);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => SubmitReviewScreen(claim: updatedClaim, user: widget.user),
                      ),
                    ).then((_) => _load());
                  });
                },
                child: const Text('Beri Ulasan', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.bold, color: Color(0xFF4CAF50))),
              ),
            ],
          ),
        );
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(result['message'] ?? 'Gagal menyelesaikan donasi'),
          backgroundColor: Colors.red,
        ));
      }
    } catch (e) {
      if (mounted) Navigator.pop(context); // Close loading
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Terjadi kesalahan: $e'),
        backgroundColor: Colors.red,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF8F5),
      appBar: AppBar(
        title: const Text('Klaim Saya', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF4CAF50),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF4CAF50)))
          : _claims.isEmpty
              ? Center(
                  child: Column(mainAxisSize: MainAxisSize.min, children: const [
                    Icon(Icons.bookmarks_outlined,
                        size: 80, color: AppColors.border),
                    const SizedBox(height: 12),
                    Text('Belum ada klaim',
                        style:
                            TextStyle(fontFamily: 'Poppins', color: AppColors.subtitle, fontSize: 16)),
                  ]),
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  color: const Color(0xFF4CAF50),
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _claims.length,
                    itemBuilder: (_, i) => _card(_claims[i]),
                  ),
                ),
    );
  }

  Widget _card(ClaimModel c) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 2))
        ],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: c.statusColor.withOpacity(0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.fastfood, color: c.statusColor, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(c.namaMakanan,
                      style: const TextStyle(
                          fontFamily: 'Poppins', fontWeight: FontWeight.bold, fontSize: 15)),
                  Text('${c.jumlahPorsi} porsi  •  ${c.lokasi}',
                      style: const TextStyle(
                          fontFamily: 'Poppins', color: AppColors.subtitle, fontSize: 12)),
                ]),
          ),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: c.statusColor.withOpacity(0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(c.statusLabel,
                style: TextStyle(
                    fontFamily: 'Poppins',
                    color: c.statusColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 12)),
          ),
        ]),

        const SizedBox(height: 12),
        const Divider(height: 1, color: AppColors.border),
        const SizedBox(height: 12),

        Row(children: [
          const Icon(Icons.person_outline_rounded, size: 14, color: AppColors.subtitle),
          const SizedBox(width: 6),
          Text('Donatur: ${c.donorNama}',
              style:
                  const TextStyle(fontFamily: 'Poppins', color: AppColors.subtitle, fontSize: 12)),
        ]),
        const SizedBox(height: 4),
        Row(children: [
          const Icon(Icons.access_time_rounded,
              size: 14, color: AppColors.subtitle),
          const SizedBox(width: 6),
          Flexible(
            child: Text('Batas Konsumsi: ${c.batasKonsumsi}',
                style: const TextStyle(
                    fontFamily: 'Poppins', color: AppColors.subtitle, fontSize: 12)),
          ),
        ]),
        const SizedBox(height: 4),
        Row(children: [
          const Icon(Icons.airport_shuttle_rounded,
              size: 14, color: AppColors.subtitle),
          const SizedBox(width: 6),
          Flexible(
            child: Text('Penjemputan: Jam ${c.jamJemput} (${c.kendaraan})',
                style: const TextStyle(
                    fontFamily: 'Poppins', color: AppColors.subtitle, fontSize: 12)),
          ),
        ]),

        // Display uploaded proof photo if confirmed
        if (c.status == 'confirmed' && c.buktiFoto.isNotEmpty) ...[
          const SizedBox(height: 12),
          const Text('Bukti Penyerahan Makanan:', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.bold, fontSize: 12, color: AppColors.textPrimary)),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: CachedNetworkImage(
              imageUrl: c.buktiFotoUrl,
              height: 130,
              width: double.infinity,
              fit: BoxFit.cover,
              placeholder: (_, __) => Container(height: 130, color: Colors.grey[100], child: const Center(child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF4CAF50)))),
              errorWidget: (_, __, ___) => Container(height: 130, color: Colors.grey[200], child: const Icon(Icons.image_not_supported_outlined, color: Colors.grey)),
            ),
          ),
        ],

        // Action button based on status
        if (c.status == 'approved') ...[
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              icon: const Icon(Icons.camera_alt_outlined, size: 18),
              label: const Text('Unggah Bukti & Selesaikan', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.bold)),
              onPressed: () => _completeClaim(c),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF4CAF50),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
        ] else if (c.status == 'confirmed') ...[
          if (!c.isReviewed) ...[
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.star_outline_rounded, size: 18),
                label: const Text('Beri Ulasan Donatur', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.bold)),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => SubmitReviewScreen(claim: c, user: widget.user),
                  ),
                ).then((_) => _load()),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF4CAF50),
                  side: const BorderSide(color: Color(0xFF4CAF50)),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
          ] else ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.green[50],
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.green[100]!),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.star_rounded, color: Colors.amber, size: 16),
                      const SizedBox(width: 4),
                      Text('Ulasan Anda (${c.reviewRating}/5)',
                          style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                              color: Color(0xFF2E7D32))),
                    ],
                  ),
                  if (c.reviewKomentar.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text('"${c.reviewKomentar}"',
                        style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 12,
                            color: Colors.black87,
                            fontStyle: FontStyle.italic)),
                  ],
                ],
              ),
            ),
          ],
        ],
      ]),
    );
  }
}
