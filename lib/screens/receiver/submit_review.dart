import 'package:flutter/material.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import '../../config/app_colors.dart';
import '../../models/user_model.dart';
import '../../models/claim_model.dart';
import '../../services/review_service.dart';

class SubmitReviewScreen extends StatefulWidget {
  final ClaimModel claim;
  final UserModel user;
  const SubmitReviewScreen(
      {super.key, required this.claim, required this.user});

  @override
  State<SubmitReviewScreen> createState() => _SubmitReviewScreenState();
}

class _SubmitReviewScreenState extends State<SubmitReviewScreen> {
  final _komentarCtrl = TextEditingController();
  double _rating = 5;
  bool _loading = false;

  Future<void> _submit() async {
    setState(() => _loading = true);
    final result = await ReviewService().submitReview(
      claimId: widget.claim.id,
      donationId: widget.claim.donationId,
      reviewerId: widget.user.id,
      rating: _rating.toInt(),
      komentar: _komentarCtrl.text.trim(),
    );

    if (!mounted) return;
    setState(() => _loading = false);

    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(result['message'] ?? ''),
      backgroundColor: result['success'] == true
          ? AppColors.success
          : AppColors.danger,
      behavior: SnackBarBehavior.floating,
    ));
    if (result['success'] == true) {
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF8F5),
      appBar: AppBar(
        title: const Text('Beri Ulasan'),
        backgroundColor: const Color(0xFF4CAF50),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(children: [
          // Donation info card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F5E9),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.fastfood,
                    color: Color(0xFF4CAF50), size: 26),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(widget.claim.namaMakanan,
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 15)),
                      Text('${widget.claim.jumlahPorsi} porsi  •  ${widget.claim.lokasi}',
                          style: const TextStyle(
                              color: AppColors.subtitle, fontSize: 12)),
                    ]),
              ),
            ]),
          ),

          const SizedBox(height: 30),

          // Rating stars
          const Text('Bagaimana pengalaman Anda?',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),

          RatingBar.builder(
            initialRating: _rating,
            minRating: 1,
            direction: Axis.horizontal,
            allowHalfRating: false,
            itemCount: 5,
            itemSize: 48,
            itemPadding:
                const EdgeInsets.symmetric(horizontal: 4),
            itemBuilder: (_, __) =>
                const Icon(Icons.star, color: Color(0xFFFFC107)),
            onRatingUpdate: (r) => setState(() => _rating = r),
          ),

          const SizedBox(height: 12),

          Text(
            _ratingLabel(_rating.toInt()),
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: _ratingColor(_rating.toInt()),
            ),
          ),

          const SizedBox(height: 28),

          // Comment field
          TextField(
            controller: _komentarCtrl,
            maxLines: 4,
            decoration: InputDecoration(
              hintText:
                  'Ceritakan pengalaman Anda (kondisi makanan, ketepatan waktu, dll)',
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14)),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide:
                    const BorderSide(color: AppColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(
                    color: Color(0xFF4CAF50), width: 2),
              ),
              contentPadding: const EdgeInsets.all(16),
            ),
          ),

          const SizedBox(height: 30),

          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton.icon(
              icon: _loading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2))
                  : const Icon(Icons.send),
              label: const Text('Kirim Ulasan',
                  style: TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold)),
              onPressed: _loading ? null : _submit,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF4CAF50),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
              ),
            ),
          ),
          const SizedBox(height: 20),
        ]),
      ),
    );
  }

  String _ratingLabel(int r) {
    switch (r) {
      case 5: return '⭐ Sangat Puas';
      case 4: return '😊 Puas';
      case 3: return '😐 Cukup';
      case 2: return '😞 Kurang Puas';
      default: return '😢 Tidak Puas';
    }
  }

  Color _ratingColor(int r) {
    if (r >= 4) return const Color(0xFF4CAF50);
    if (r == 3) return const Color(0xFFFF9800);
    return const Color(0xFFF44336);
  }
}
