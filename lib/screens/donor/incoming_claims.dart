import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../config/app_colors.dart';
import '../../models/user_model.dart';
import '../../models/claim_model.dart';
import '../../services/claim_service.dart';

class IncomingClaimsScreen extends StatefulWidget {
  final UserModel user;
  const IncomingClaimsScreen({super.key, required this.user});

  @override
  State<IncomingClaimsScreen> createState() => _IncomingClaimsScreenState();
}

class _IncomingClaimsScreenState extends State<IncomingClaimsScreen> {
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
        .getClaims(donorId: widget.user.id.toString());
    if (mounted) setState(() { _claims = data; _loading = false; });
  }

  Future<void> _respond(ClaimModel claim, String action) async {
    final label = action == 'approved' ? 'menerima' : 'menolak';
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: Colors.white,
        title: const Text('Konfirmasi', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
        content: Text(
            'Apakah Anda yakin ingin $label klaim dari ${claim.receiverNama}?',
            style: const TextStyle(fontFamily: 'Poppins', fontSize: 14, color: AppColors.subtitle)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal', style: TextStyle(fontFamily: 'Poppins', color: AppColors.subtitle, fontWeight: FontWeight.bold))),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: action == 'approved'
                  ? AppColors.primary
                  : AppColors.danger,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              elevation: 0,
            ),
            child: Text(action == 'approved' ? 'Terima' : 'Tolak',
                style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    final result = await ClaimService()
        .respondClaim(claimId: claim.id, action: action);

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(result['message'] ?? '', style: const TextStyle(fontFamily: 'Poppins')),
      backgroundColor: result['success'] == true
          ? AppColors.primary
          : AppColors.danger,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      margin: const EdgeInsets.all(16),
    ));
    if (result['success'] == true) _load();
  }

  String _foodEmoji(String name) {
    final n = name.toLowerCase();
    if (n.contains('nasi') || n.contains('rice')) return '🍚';
    if (n.contains('roti') || n.contains('bread')) return '🍞';
    if (n.contains('ayam') || n.contains('chicken')) return '🍗';
    if (n.contains('sayur')) return '🥦';
    if (n.contains('buah')) return '🍊';
    if (n.contains('kue') || n.contains('cake')) return '🍰';
    if (n.contains('mie') || n.contains('mie')) return '🍜';
    if (n.contains('soto') || n.contains('sup')) return '🍲';
    return '🍱';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffold,
      appBar: AppBar(
        title: const Text('Permintaan Klaim', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w800)),
        backgroundColor: AppColors.secondary,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.secondary))
          : _claims.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: AppColors.secondaryPale,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.inbox_rounded,
                            size: 64, color: AppColors.secondary),
                      ),
                      const SizedBox(height: 16),
                      const Text('Belum ada permintaan klaim',
                          style: TextStyle(
                              fontFamily: 'Poppins',
                              color: AppColors.subtitle, 
                              fontSize: 16)),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: () => _load(),
                        icon: const Icon(Icons.refresh, size: 16),
                        label: const Text('Refresh', style: TextStyle(fontFamily: 'Poppins')),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.secondary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  color: AppColors.secondary,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(20),
                    itemCount: _claims.length,
                    itemBuilder: (_, i) => _claimCard(_claims[i]),
                  ),
                ),
    );
  }

  Widget _claimCard(ClaimModel c) {
    final isPending = c.status == 'pending';
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 10,
              offset: const Offset(0, 3))
        ],
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppColors.secondaryPale,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(Icons.groups_rounded,
                        color: AppColors.secondary, size: 24),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(c.receiverNama,
                              style: const TextStyle(
                                  fontFamily: 'Poppins',
                                  fontWeight: FontWeight.w800, 
                                  color: AppColors.textPrimary,
                                  fontSize: 15)),
                          Text(c.receiverTelepon,
                              style: const TextStyle(
                                  fontFamily: 'Poppins',
                                  color: AppColors.subtitle, 
                                  fontSize: 12)),
                        ]),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 6),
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
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: AppColors.scaffold,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(children: [
                    Text(_foodEmoji(c.namaMakanan), style: const TextStyle(fontSize: 24)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(c.namaMakanan,
                              style: const TextStyle(
                                  fontFamily: 'Poppins',
                                  fontWeight: FontWeight.w700, 
                                  color: AppColors.textPrimary,
                                  fontSize: 14)),
                          Text('${c.jumlahPorsi} porsi',
                              style: const TextStyle(
                                  fontFamily: 'Poppins',
                                  color: AppColors.secondary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                  ]),
                ),
                const SizedBox(height: 12),
                
                // Rencana Penjemputan
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.blue[50],
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.blue[100]!),
                  ),
                  child: Row(children: [
                    const Icon(Icons.airport_shuttle_outlined, size: 16, color: Colors.blue),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Rencana Penjemputan: Jam ${c.jamJemput} (${c.kendaraan})',
                        style: const TextStyle(fontFamily: 'Poppins', color: Colors.blue, fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ]),
                ),

                if (c.pesan.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF9E6),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.chat_bubble_outline_rounded, size: 16, color: Color(0xFFFBC02D)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text('"${c.pesan}"',
                              style: const TextStyle(
                                  fontFamily: 'Poppins',
                                  color: AppColors.textSecondary,
                                  fontStyle: FontStyle.italic,
                                  fontSize: 13)),
                        ),
                      ],
                    ),
                  ),
                ],

                // Bukti Foto jika Selesai
                if (c.status == 'confirmed' && c.buktiFoto.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  const Text('Bukti Penyerahan (Penerima):', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.bold, fontSize: 12, color: AppColors.textPrimary)),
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
              ],
            ),
          ),
          if (isPending)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: Row(children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.close_rounded, size: 18),
                    label: const Text('Tolak', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.bold)),
                    onPressed: () => _respond(c, 'rejected'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.danger,
                      side: const BorderSide(color: AppColors.danger),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.check_rounded, size: 18),
                    label: const Text('Terima', style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.bold)),
                    onPressed: () => _respond(c, 'approved'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      elevation: 0,
                    ),
                  ),
                ),
              ]),
            ),
        ],
      ),
    );
  }
}
