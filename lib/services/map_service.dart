// Map service — placeholder
// Bisa dikembangkan dengan geolocator / google_maps di masa mendatang
class MapService {
  static Future<Map<String, double>?> getCurrentLocation() async {
    // TODO: implementasi dengan geolocator
    return {'lat': -6.2088, 'lng': 106.8456}; // Jakarta default
  }

  static double calculateDistance(
      double lat1, double lng1, double lat2, double lng2) {
    // Simple approximation
    final dlat = (lat2 - lat1).abs();
    final dlng = (lng2 - lng1).abs();
    return (dlat * 111 + dlng * 111) * 1000; // meters
  }
}
