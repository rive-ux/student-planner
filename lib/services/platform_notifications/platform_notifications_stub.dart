class PlatformNotifications {
  static String get permissionStatus => 'unsupported';

  static bool get isSupported => false;

  static bool get isGranted => false;

  static bool get isDenied => false;

  static Future<bool> requestPermission() async => false;

  static Future<void> syncPermissionFromSystem() async {}

  static void show({required String title, required String body}) {}

  static void showTestNotification() {}
}
