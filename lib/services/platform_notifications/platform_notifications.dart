export 'platform_notifications_stub.dart'
    if (dart.library.io) 'platform_notifications_io.dart'
    if (dart.library.js_interop) 'platform_notifications_web.dart';
