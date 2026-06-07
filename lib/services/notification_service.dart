// Notification service — placeholder untuk notifikasi push
// Bisa dikembangkan dengan firebase_messaging di masa mendatang
class NotificationService {
  static Future<void> showLocalNotification({
    required String title,
    required String body,
  }) async {
    // TODO: Implementasi dengan flutter_local_notifications
    // ignore: avoid_print
    print('[Notification] $title: $body');
  }
}
