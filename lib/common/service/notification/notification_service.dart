/// Service xử lý Push Notification (Firebase Cloud Messaging).
///
/// Hỗ trợ 3 trạng thái nhận notification:
/// - **Foreground**: App đang mở → hiển thị local notification
/// - **Background**: App chạy nền → hệ thống tự hiển thị, xử lý khi user tap
/// - **Terminated**: App đã tắt → xử lý khi user tap mở app
///
/// Cách dùng:
/// ```dart
/// // Gọi 1 lần trong main.dart hoặc app.dart
/// await NotificationService.instance.init();
/// ```
library;

import 'dart:convert';
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Handler chạy ở background isolate (phải là top-level function).
/// Firebase gọi hàm này khi nhận notification trong trạng thái background/terminated.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  if (kDebugMode) print('>>> Background message: ${message.messageId}');
  NotificationService.instance._onReceiveNotification(message.data);
}

class NotificationService {
  NotificationService._();
  static final instance = NotificationService._();

  FirebaseMessaging get _messaging => FirebaseMessaging.instance;
  final _localNotifications = FlutterLocalNotificationsPlugin();

  /// Channel hiển thị notification trên Android
  static const _androidChannel = AndroidNotificationChannel(
    'high_importance_channel',
    'Thông báo quan trọng',
    description: 'Channel dùng cho các thông báo quan trọng',
    importance: Importance.high,
  );

  bool _initialized = false;

  // ---------------------------------------------------------------------------
  // Khởi tạo
  // ---------------------------------------------------------------------------

  /// Khởi tạo notification service khi Firebase app mặc định đã sẵn sàng.
  Future<void> init() async {
    if (_initialized) return;
    if (!Firebase.apps.any((app) => app.name == defaultFirebaseAppName)) return;

    // Xin quyền notification
    await _requestPermission();

    // Đăng ký background handler
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    // Cấu hình local notifications (hiển thị khi app foreground)
    await _setupLocalNotifications();

    // Lắng nghe các trạng thái nhận notification
    _listenForeground();
    _listenBackgroundTap();
    await _checkTerminatedTap();

    _initialized = true;

    if (kDebugMode) {
      final token = await _messaging.getToken();
      print('>>> FCM Token: $token');
    }
  }

  // ---------------------------------------------------------------------------
  // Xin quyền
  // ---------------------------------------------------------------------------

  Future<void> _requestPermission() async {
    await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    // iOS: cho phép hiển thị notification khi app đang mở
    await _messaging.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );
  }

  // ---------------------------------------------------------------------------
  // Setup Local Notifications
  // ---------------------------------------------------------------------------

  Future<void> _setupLocalNotifications() async {
    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );

    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    await _localNotifications.initialize(
      settings: const InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      ),
      // Khi user tap vào notification (foreground local notification)
      onDidReceiveNotificationResponse: _onTapNotification,
    );

    // Tạo notification channel cho Android
    if (Platform.isAndroid) {
      await _localNotifications
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(_androidChannel);
    }
  }

  // ---------------------------------------------------------------------------
  // Lắng nghe notification theo trạng thái
  // ---------------------------------------------------------------------------

  /// FOREGROUND: App đang mở → hiển thị local notification
  void _listenForeground() {
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      if (kDebugMode) {
        print('>>> Foreground message: ${message.notification?.title}');
      }

      _showLocalNotification(message);
      _onReceiveNotification(message.data);
    });
  }

  /// BACKGROUND: User tap vào notification khi app đang chạy nền
  void _listenBackgroundTap() {
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      if (kDebugMode) {
        print('>>> Background tap: ${message.notification?.title}');
      }

      _onTapOpenApp(message.data);
    });
  }

  /// TERMINATED: Kiểm tra nếu app được mở từ notification khi đã tắt
  Future<void> _checkTerminatedTap() async {
    final initialMessage = await _messaging.getInitialMessage();
    if (initialMessage != null) {
      if (kDebugMode) {
        print('>>> Terminated tap: ${initialMessage.notification?.title}');
      }

      _onTapOpenApp(initialMessage.data);
    }
  }

  // ---------------------------------------------------------------------------
  // Hiển thị Local Notification (khi app foreground)
  // ---------------------------------------------------------------------------

  /// Hiển thị notification trên thanh trạng thái khi app đang mở.
  void _showLocalNotification(RemoteMessage message) {
    final notification = message.notification;
    if (notification == null) return;

    _localNotifications.show(
      id: notification.hashCode,
      title: notification.title,
      body: notification.body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _androidChannel.id,
          _androidChannel.name,
          channelDescription: _androidChannel.description,
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      // Đính kèm data để xử lý khi user tap
      payload: jsonEncode(message.data),
    );
  }

  // ---------------------------------------------------------------------------
  // Xử lý khi user tap vào local notification
  // ---------------------------------------------------------------------------

  void _onTapNotification(NotificationResponse response) {
    if (response.payload == null) return;

    try {
      final data = jsonDecode(response.payload!) as Map<String, dynamic>;
      _onTapOpenApp(data);
    } catch (_) {}
  }

  // ---------------------------------------------------------------------------
  // Hàm xử lý chung — VIẾT LOGIC CỦA BẠN TẠI ĐÂY
  // ---------------------------------------------------------------------------

  /// Được gọi mỗi khi nhận notification (foreground + background).
  /// Dùng để cập nhật UI, badge, state,... mà KHÔNG cần user tap.
  ///
  /// `data` là payload từ FCM.
  void _onReceiveNotification(Map<String, dynamic> data) {
    // TODO: Viết logic xử lý khi nhận notification tại đây
    // Ví dụ: cập nhật badge, refresh danh sách,...
    if (kDebugMode) print('>>> onReceiveNotification: $data');
  }

  /// Được gọi khi user tap vào notification để mở app.
  /// Dùng để điều hướng đến màn hình tương ứng.
  ///
  /// `data` là payload từ FCM.
  void _onTapOpenApp(Map<String, dynamic> data) {
    // TODO: Viết logic điều hướng khi tap notification tại đây
    // Ví dụ: Get.toNamed(Routes.detail, arguments: data);
    if (kDebugMode) print('>>> onTapOpenApp: $data');
  }

  // ---------------------------------------------------------------------------
  // Tiện ích
  // ---------------------------------------------------------------------------

  /// Lấy FCM token hiện tại (dùng để gửi notification từ server).
  Future<String?> getToken() => _messaging.getToken();

  /// Đăng ký nhận notification theo topic.
  Future<void> subscribeToTopic(String topic) =>
      _messaging.subscribeToTopic(topic);

  /// Huỷ đăng ký topic.
  Future<void> unsubscribeFromTopic(String topic) =>
      _messaging.unsubscribeFromTopic(topic);
}
