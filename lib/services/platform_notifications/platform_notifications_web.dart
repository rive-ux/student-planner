import 'dart:js_interop';

import 'package:web/web.dart' as web;

class PlatformNotifications {
  static String get permissionStatus => web.Notification.permission;

  static bool get isSupported => true;

  static bool get isGranted => permissionStatus == 'granted';

  static bool get isDenied => permissionStatus == 'denied';

  static Future<bool> requestPermission() async {
    if (isGranted) return true;
    if (isDenied) return false;

    final result = await web.Notification.requestPermission().toDart;
    return result.toDart == 'granted';
  }

  static Future<void> syncPermissionFromSystem() async {}

  static void show({required String title, required String body}) {
    if (!isGranted) return;
    web.Notification(title, web.NotificationOptions(body: body));
  }

  static void showTestNotification() {
    show(
      title: 'Reminder',
      body: 'Reminder: Test notification is working',
    );
  }
}
