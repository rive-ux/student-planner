import '../notification_service.dart';

/// Desktop / mobile (non-web) notifications via flutter_local_notifications.
class PlatformNotifications {
  static bool _granted = false;

  static String get permissionStatus {
    if (!_granted) return 'default';
    return 'granted';
  }

  static bool get isSupported => true;

  static bool get isGranted => _granted;

  static bool get isDenied => false;

  static Future<bool> requestPermission() async {
    final granted = await NotificationService.requestPermission();
    _granted = granted;
    return granted;
  }

  /// Call after [NotificationService.initialize] so reminders can fire on desktop.
  static Future<void> syncPermissionFromSystem() async {
    _granted = await NotificationService.areNotificationsAllowed();
  }

  static void show({required String title, required String body}) {
    NotificationService.showNow(title: title, body: body);
  }

  static void showTestNotification() {
    show(
      title: 'Reminder',
      body: 'Reminder: Test notification is working',
    );
  }
}
