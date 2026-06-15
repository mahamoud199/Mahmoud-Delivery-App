import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';

// الدالة المسؤولة عن معالجة الإشعارات في الخلفية (Background)
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  debugPrint("Background message ID: ${message.messageId}");
  // يمكن هنا تحديث قاعدة البيانات أو إجراء أي مهام خفيفة
}

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FirebaseMessaging _fcm = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications = FlutterLocalNotificationsPlugin();

  Future<void> init() async {
    // 1. طلب الصلاحيات الأساسية (الإشعارات والكاميرا والموقع)
    await requestPermissions();

    // 2. إعداد إشعارات Local Notifications
    const AndroidInitializationSettings androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const DarwinInitializationSettings iosInit = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    const InitializationSettings initSettings = InitializationSettings(android: androidInit, iOS: iosInit);
    await _localNotifications.initialize(
      settings: initSettings,
    );

    // 3. إعداد Firebase Cloud Messaging
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

    // استقبال الإشعارات والتطبيق مفتوح (Foreground)
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      debugPrint("Foreground message received: ${message.notification?.title}");
      if (message.notification != null) {
        _showLocalNotification(message);
      }
    });

    // جلب التوكن الخاص بالجهاز (لإرسال إشعارات مخصصة له)
    try {
      String? token = await _fcm.getToken();
      debugPrint("FCM Device Token: $token");
      // TODO: يمكنك حفظ هذا التوكن في قاعدة البيانات لربطه بالمستخدم
    } catch (e) {
      debugPrint("FCM Token Error: $e");
    }
  }

  /// طلب الصلاحيات المطلوبة من المستخدم
  Future<void> requestPermissions() async {
    // طلب صلاحيات الإشعارات من Firebase (للـ iOS والأنظمة الحديثة)
    await _fcm.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    // طلب صلاحيات متعددة عبر permission_handler (إشعارات، كاميرا)
    Map<Permission, PermissionStatus> statuses = await [
      Permission.notification,
      Permission.camera,
    ].request();

    debugPrint("Notification permission: ${statuses[Permission.notification]}");
    debugPrint("Camera permission: ${statuses[Permission.camera]}");
  }

  /// عرض الإشعار المنبثق باستخدام Local Notifications
  Future<void> _showLocalNotification(RemoteMessage message) async {
    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'mahmoud_delivery_channel',
      'Mahmoud Delivery Notifications',
      channelDescription: 'قناة الإشعارات الخاصة بتطبيق وصّل',
      importance: Importance.max,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
    );
    const NotificationDetails platformDetails = NotificationDetails(
      android: androidDetails,
      iOS: DarwinNotificationDetails(),
    );

    await _localNotifications.show(
      id: message.hashCode,
      title: message.notification?.title ?? 'إشعار جديد',
      body: message.notification?.body ?? '',
      notificationDetails: platformDetails,
    );
  }

  /// دالة لإرسال إشعار محلي بشكل مباشر (للاختبار أو للأحداث المحلية)
  Future<void> showLocalNotification({required String title, required String body}) async {
    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'mahmoud_delivery_local',
      'Local Notifications',
      importance: Importance.max,
      priority: Priority.high,
    );
    const NotificationDetails platformDetails = NotificationDetails(
      android: androidDetails,
      iOS: DarwinNotificationDetails(),
    );

    await _localNotifications.show(
      id: DateTime.now().millisecond,
      title: title,
      body: body,
      notificationDetails: platformDetails,
    );

  }
}
