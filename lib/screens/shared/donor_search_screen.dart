import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:cached_network_image/cached_network_image.dart';
import '../../config/api_config.dart';
import '../../config/app_colors.dart';
import '../../models/user_model.dart';
import '../../models/donation_model.dart';
import '../../services/auth_service.dart';
import '../receiver/donation_detail_screen.dart';

class DonorSearchScreen extends StatefulWidget {
  final UserModel currentUser;
  const DonorSearchScreen({super.key, required this.currentUser});

  @override
  State<DonorSearchScreen> createState() => _DonorSearchScreenState();
}

class _DonorSearchScreenState extends State<DonorSearchScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  List<Map<String, dynamic>> _donors = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _performSearch();
  }

  Future<void> _performSearch() async {
    setState(() => _loading = true);
    final results = await AuthService().fetchDonors(search: _searchCtrl.text);
    if (mounted) {
      setState(() {
        _donors = results;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffold,
      appBar: AppBar(
        title: const Text(
          'Cari Donatur',
          style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.bold, color: AppColors.textPrimary),
        ),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        centerTitle: true,
      ),
      body: Column(
        children: [
          // Search input card
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.white,
            child: TextField(
              controller: _searchCtrl,
              onChanged: (_) => _performSearch(),
              decoration: InputDecoration(
                hintText: 'Cari nama donatur atau alamat...',
                prefixIcon: const Icon(Icons.search_rounded, color: AppColors.primary),
                suffixIcon: _searchCtrl.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded, color: AppColors.subtitle),
                        onPressed: () {
                          _searchCtrl.clear();
                          _performSearch();
                        },
                      )
                    : null,
                contentPadding: const EdgeInsets.symmetric(vertical: 16),
                filled: true,
                fillColor: AppColors.scaffold,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                : _donors.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: const BoxDecoration(
                                color: AppColors.primaryPale,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.store_outlined, size: 48, color: AppColors.primary),
                            ),
                            const SizedBox(height: 16),
                            const Text(
                              'Donatur Tidak Ditemukan',
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Coba ketik kata kunci pencarian lainnya',
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                color: AppColors.subtitle,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _donors.length,
                        itemBuilder: (context, index) {
                          final donor = _donors[index];
                          final int totalDonasi = donor['total_donations'] ?? 0;
                          final int aktifDonasi = donor['active_donations'] ?? 0;
                          final double rating = (donor['avg_rating'] as num?)?.toDouble() ?? 0.0;
                          final int reviewCount = donor['review_count'] ?? 0;
                          final String avatar = donor['foto'] ?? '';
                          final String avatarUrl = avatar.isNotEmpty
                              ? '${ApiConfig.baseUrl}/$avatar'
                              : '';

                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: AppColors.border),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.02),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                )
                              ],
                            ),
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(20),
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => DonorProfileDetailScreen(
                                      donor: donor,
                                      currentUser: widget.currentUser,
                                    ),
                                  ),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Row(
                                    children: [
                                      CircleAvatar(
                                        radius: 28,
                                        backgroundColor: AppColors.secondary.withOpacity(0.1),
                                        backgroundImage: avatarUrl.isNotEmpty
                                            ? CachedNetworkImageProvider(avatarUrl)
                                            : null,
                                        child: avatarUrl.isEmpty
                                            ? const Icon(Icons.store_outlined, size: 28, color: AppColors.secondary)
                                            : null,
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Expanded(
                                                  child: Text(
                                                    donor['nama'] ?? '',
                                                    style: const TextStyle(
                                                      fontFamily: 'Poppins',
                                                      fontWeight: FontWeight.bold,
                                                      fontSize: 15,
                                                      color: AppColors.textPrimary,
                                                    ),
                                                    maxLines: 1,
                                                    overflow: TextOverflow.ellipsis,
                                                  ),
                                                ),
                                                const SizedBox(width: 4),
                                                const Icon(Icons.verified_rounded, color: AppColors.success, size: 16),
                                              ],
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              donor['alamat'] ?? 'Alamat tidak diatur',
                                              style: const TextStyle(
                                                fontFamily: 'Poppins',
                                                fontSize: 12,
                                                color: AppColors.subtitle,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                            const SizedBox(height: 8),
                                            Row(
                                              children: [
                                                const Icon(Icons.star_rounded, color: Colors.amber, size: 16),
                                                const SizedBox(width: 4),
                                                Text(
                                                  rating > 0 ? '$rating ($reviewCount ulasan)' : 'Belum ada rating',
                                                  style: const TextStyle(
                                                    fontFamily: 'Poppins',
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w600,
                                                    color: AppColors.textSecondary,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      // Right arrow and stats bubble
                                      Column(
                                        crossAxisAlignment: CrossAxisAlignment.end,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                            decoration: BoxDecoration(
                                              color: AppColors.secondary.withOpacity(0.08),
                                              borderRadius: BorderRadius.circular(12),
                                            ),
                                            child: Text(
                                              '$totalDonasi Donasi',
                                              style: const TextStyle(
                                                fontFamily: 'Poppins',
                                                fontSize: 11,
                                                fontWeight: FontWeight.bold,
                                                color: AppColors.secondary,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          if (aktifDonasi > 0)
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                              decoration: BoxDecoration(
                                                color: AppColors.success.withOpacity(0.08),
                                                borderRadius: BorderRadius.circular(10),
                                              ),
                                              child: Text(
                                                '$aktifDonasi Aktif',
                                                style: const TextStyle(
                                                  fontFamily: 'Poppins',
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.bold,
                                                  color: AppColors.success,
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}

class DonorProfileDetailScreen extends StatefulWidget {
  final Map<String, dynamic> donor;
  final UserModel currentUser;
  const DonorProfileDetailScreen({super.key, required this.donor, required this.currentUser});

  @override
  State<DonorProfileDetailScreen> createState() => _DonorProfileDetailScreenState();
}

class _DonorProfileDetailScreenState extends State<DonorProfileDetailScreen> with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;
  List<DonationModel> _activeDonations = [];
  List<DonationModel> _historyDonations = [];
  List<Map<String, dynamic>> _reviews = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 3, vsync: this);
    _loadDonorDetails();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadDonorDetails() async {
    setState(() => _loading = true);
    final donorId = widget.donor['id'].toString();
    try {
      // 1. Fetch active donations (status: tersedia)
      final activeUri = Uri.parse(ApiConfig.getDonations).replace(queryParameters: {
        'donor_id': donorId,
        'status': 'tersedia',
      });
      final activeRes = await http.get(activeUri);
      final activeDecoded = jsonDecode(activeRes.body);

      // 2. Fetch history donations (status: selesai)
      final historyUri = Uri.parse(ApiConfig.getDonations).replace(queryParameters: {
        'donor_id': donorId,
        'status': 'selesai',
      });
      final historyRes = await http.get(historyUri);
      final historyDecoded = jsonDecode(historyRes.body);

      // 3. Fetch reviews
      final reviewsUri = Uri.parse(ApiConfig.getReviews).replace(queryParameters: {
        'user_id': donorId,
        'role': 'donatur',
      });
      final reviewsRes = await http.get(reviewsUri);
      final reviewsDecoded = jsonDecode(reviewsRes.body);

      if (mounted) {
        setState(() {
          if (activeDecoded['success'] == true) {
            final List list = activeDecoded['data'] ?? [];
            _activeDonations = list.map((x) => DonationModel.fromJson(x)).toList();
          }
          if (historyDecoded['success'] == true) {
            final List list = historyDecoded['data'] ?? [];
            _historyDonations = list.map((x) => DonationModel.fromJson(x)).toList();
          }
          if (reviewsDecoded['success'] == true) {
            _reviews = List<Map<String, dynamic>>.from(reviewsDecoded['data'] ?? []);
          }
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  double get _avgRating {
    if (_reviews.isEmpty) return 0.0;
    final total = _reviews.fold<int>(0, (sum, item) => sum + (int.tryParse(item['rating'].toString()) ?? 0));
    return total / _reviews.length;
  }

  @override
  Widget build(BuildContext context) {
    final avatar = widget.donor['foto'] ?? '';
    final String avatarUrl = avatar.isNotEmpty
        ? '${ApiConfig.baseUrl}/$avatar'
        : '';

    return Scaffold(
      backgroundColor: AppColors.scaffold,
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : CustomScrollView(
              slivers: [
                SliverAppBar(
                  expandedHeight: 240,
                  pinned: true,
                  backgroundColor: AppColors.secondary,
                  foregroundColor: Colors.white,
                  flexibleSpace: FlexibleSpaceBar(
                    background: Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [AppColors.secondary, Color(0xFFE59866)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const SizedBox(height: 50),
                          CircleAvatar(
                            radius: 38,
                            backgroundColor: Colors.white.withOpacity(0.25),
                            child: CircleAvatar(
                              radius: 35,
                              backgroundColor: Colors.white,
                              backgroundImage: avatarUrl.isNotEmpty
                                  ? CachedNetworkImageProvider(avatarUrl)
                                  : null,
                              child: avatarUrl.isEmpty
                                  ? const Icon(Icons.store_outlined, size: 35, color: AppColors.secondary)
                                  : null,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                widget.donor['nama'] ?? '',
                                style: const TextStyle(
                                  fontFamily: 'Poppins',
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(width: 6),
                              const Icon(Icons.verified_rounded, color: Colors.white, size: 18),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            widget.donor['email'] ?? '',
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              color: Colors.white70,
                              fontSize: 12,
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
                        // Stats row card
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: AppColors.border),
                            boxShadow: [
                              BoxShadow(color: Colors.black.withOpacity(0.01), blurRadius: 8)
                            ],
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _donorStatColumn('Total Donasi', '${widget.donor['total_donations'] ?? 0}'),
                              Container(height: 24, width: 1, color: AppColors.border),
                              _donorStatColumn('Aktif', '${_activeDonations.length}'),
                              Container(height: 24, width: 1, color: AppColors.border),
                              Row(
                                children: [
                                  const Icon(Icons.star_rounded, color: Colors.amber, size: 20),
                                  const SizedBox(width: 4),
                                  _donorStatColumn('Rating', _avgRating > 0 ? _avgRating.toStringAsFixed(1) : '-'),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        // Quick Contact Info Card
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Column(
                            children: [
                              _infoRow(Icons.phone_outlined, 'No. Telepon', widget.donor['telepon'] ?? '-'),
                              const Divider(height: 24, color: AppColors.border),
                              _infoRow(Icons.location_on_outlined, 'Alamat Lengkap', widget.donor['alamat'] ?? '-'),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        // Tab selectors
                        Container(
                          height: 48,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: TabBar(
                            controller: _tabCtrl,
                            indicatorColor: AppColors.secondary,
                            labelColor: AppColors.secondary,
                            unselectedLabelColor: AppColors.subtitle,
                            labelStyle: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.bold, fontSize: 12),
                            tabs: const [
                              Tab(text: 'Donasi Aktif'),
                              Tab(text: 'Riwayat'),
                              Tab(text: 'Ulasan'),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SliverFillRemaining(
                  hasScrollBody: true,
                  child: TabBarView(
                    controller: _tabCtrl,
                    children: [
                      _buildActiveDonationsTab(),
                      _buildHistoryDonationsTab(),
                      _buildReviewsTab(),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  Widget _donorStatColumn(String label, String val) {
    return Column(
      children: [
        Text(
          val,
          style: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 18,
            fontWeight: FontWeight.w900,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 10,
            color: AppColors.subtitle,
          ),
        ),
      ],
    );
  }

  Widget _infoRow(IconData icon, String label, String val) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppColors.secondary.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 18, color: AppColors.secondary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontFamily: 'Poppins', color: AppColors.subtitle, fontSize: 10)),
              const SizedBox(height: 2),
              Text(
                val,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildActiveDonationsTab() {
    if (_activeDonations.isEmpty) {
      return _buildEmptyTab(Icons.restaurant_menu_outlined, 'Tidak ada donasi aktif', 'Donatur belum membuat donasi yang tersedia saat ini.');
    }
    return _buildDonationList(_activeDonations);
  }

  Widget _buildHistoryDonationsTab() {
    if (_historyDonations.isEmpty) {
      return _buildEmptyTab(Icons.history_rounded, 'Belum ada riwayat', 'Donatur belum pernah menyelesaikan pembagian donasi.');
    }
    return _buildDonationList(_historyDonations);
  }

  Widget _buildReviewsTab() {
    if (_reviews.isEmpty) {
      return _buildEmptyTab(Icons.star_outline_rounded, 'Belum ada ulasan', 'Belum ada ulasan yang ditinggalkan oleh penerima manfaat.');
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _reviews.length,
      physics: const NeverScrollableScrollPhysics(),
      itemBuilder: (context, index) {
        final rev = _reviews[index];
        final int rating = int.tryParse(rev['rating'].toString()) ?? 5;
        final String comment = rev['komentar'] ?? '';
        final String date = rev['created_at'] ?? '';
        final String food = rev['nama_makanan'] ?? '';
        final String reviewer = rev['reviewer_name'] ?? 'Penerima';
        final String reviewerAvatar = rev['reviewer_avatar'] ?? '';
        final String reviewerAvatarUrl = reviewerAvatar.isNotEmpty
            ? '${ApiConfig.baseUrl}/$reviewerAvatar'
            : '';

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: AppColors.secondary.withOpacity(0.1),
                    backgroundImage: reviewerAvatarUrl.isNotEmpty
                        ? CachedNetworkImageProvider(reviewerAvatarUrl)
                        : null,
                    child: reviewerAvatarUrl.isEmpty
                        ? const Icon(Icons.person, size: 18, color: AppColors.secondary)
                        : null,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          reviewer,
                          style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.textPrimary),
                        ),
                        Text(
                          'Donasi: $food',
                          style: const TextStyle(fontFamily: 'Poppins', fontSize: 10, color: AppColors.subtitle),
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
                  decoration: BoxDecoration(color: AppColors.scaffold, borderRadius: BorderRadius.circular(10)),
                  child: Text(
                    '"$comment"',
                    style: const TextStyle(fontFamily: 'Poppins', fontSize: 12, fontStyle: FontStyle.italic, color: AppColors.textPrimary),
                  ),
                ),
              ],
              const SizedBox(height: 6),
              Align(
                alignment: Alignment.bottomRight,
                child: Text(
                  date,
                  style: const TextStyle(fontFamily: 'Poppins', fontSize: 9, color: AppColors.subtitle),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildEmptyTab(IconData icon, String title, String sub) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 40, color: AppColors.subtitle.withOpacity(0.6)),
            const SizedBox(height: 12),
            Text(title, style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textPrimary)),
            const SizedBox(height: 4),
            Text(sub, style: const TextStyle(fontFamily: 'Poppins', fontSize: 12, color: AppColors.subtitle), textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }

  Widget _buildDonationList(List<DonationModel> list) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: list.length,
      physics: const NeverScrollableScrollPhysics(),
      itemBuilder: (context, index) {
        final d = list[index];
        return Card(
          elevation: 0,
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: AppColors.border),
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.all(12),
            leading: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: d.fotoUrl.isNotEmpty
                  ? CachedNetworkImage(
                      imageUrl: d.fotoUrl,
                      width: 55,
                      height: 55,
                      fit: BoxFit.cover,
                      errorWidget: (context, url, error) => _buildPlaceholderFoodIcon(),
                    )
                  : _buildPlaceholderFoodIcon(),
            ),
            title: Text(
              d.namaMakanan,
              style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.textPrimary),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 4),
                Text(
                  '${d.jumlahPorsi} porsi • ${d.lokasi}',
                  style: const TextStyle(fontFamily: 'Poppins', fontSize: 11, color: AppColors.subtitle),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: d.statusColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    d.statusLabel,
                    style: TextStyle(fontFamily: 'Poppins', fontSize: 10, fontWeight: FontWeight.bold, color: d.statusColor),
                  ),
                ),
              ],
            ),
            trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.subtitle),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => DonationDetailScreen(donation: d, user: widget.currentUser),
                ),
              ).then((_) => _loadDonorDetails());
            },
          ),
        );
      },
    );
  }

  Widget _buildPlaceholderFoodIcon() {
    return Container(
      width: 55,
      height: 55,
      color: AppColors.primaryPale,
      child: const Icon(Icons.restaurant, color: AppColors.primary, size: 24),
    );
  }
}
