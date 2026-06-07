import 'package:flutter/foundation.dart' show kIsWeb;

class ApiConfig {
  /// Otomatis pilih URL berdasarkan platform:
  /// - Web (Chrome/browser) → localhost
  /// - Android Emulator    → 10.0.2.2
  /// - HP Fisik            → ganti dengan IP laptop (contoh: 192.168.1.10)
  static String get baseUrl {
    if (kIsWeb) {
      return "http://localhost/mealbridge_api";
    }
    // Android emulator: gunakan 10.0.2.2
    // HP fisik: ganti dengan IP lokal laptop Anda
    return "http://10.0.2.2/mealbridge_api";
  }

  // Endpoints
  static String get login          => "$baseUrl/login.php";
  static String get register       => "$baseUrl/register.php";
  static String get getDonations   => "$baseUrl/get_donations.php";
  static String get addDonation    => "$baseUrl/add_donation.php";
  static String get claimDonation  => "$baseUrl/claim_donation.php";
  static String get getClaims      => "$baseUrl/get_claims.php";
  static String get respondClaim   => "$baseUrl/respond_claim.php";
  static String get submitReview   => "$baseUrl/submit_review.php";
  static String get getStats       => "$baseUrl/get_stats.php";
  static String get getUsers       => "$baseUrl/get_users.php";
  static String get verifyUser       => "$baseUrl/verify_user.php";
  static String get updateProfile    => "$baseUrl/update_profile.php";
  static String get completeClaim    => "$baseUrl/complete_claim.php";
  static String get getNotifications => "$baseUrl/get_notifications.php";
  static String get getReviews       => "$baseUrl/get_reviews.php";
  static String get getDonors        => "$baseUrl/get_donors.php";
  static String get uploadsUrl       => "$baseUrl/uploads/donations/";
  static String get uploadsAvatarUrl => "$baseUrl/uploads/avatars/";
  static String get nominatimSearch  => "https://nominatim.openstreetmap.org/search";
}
