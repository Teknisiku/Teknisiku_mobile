import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:teknisiku/service/auth_service.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  print("Handling a background message: ${message.messageId}");
}

class PushNotificationService {
  static final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;
  static final FlutterLocalNotificationsPlugin _localNotificationsPlugin = FlutterLocalNotificationsPlugin();

  static Future<void> initialize() async {
    // Register background handler
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

    // 1. Request permissions
    NotificationSettings settings = await _firebaseMessaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    if (settings.authorizationStatus == AuthorizationStatus.authorized) {
      print('User granted permission');
    } else {
      print('User declined or has not accepted permission');
    }

    // 2. Setup Local Notifications for Foreground
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const InitializationSettings initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
    );
    await _localNotificationsPlugin.initialize(settings: initializationSettings);

    // 3. Handle Foreground Messages
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      RemoteNotification? notification = message.notification;
      AndroidNotification? android = message.notification?.android;

      if (notification != null && android != null) {
        _localNotificationsPlugin.show(
          id: notification.hashCode,
          title: notification.title,
          body: notification.body,
          notificationDetails: NotificationDetails(
            android: AndroidNotificationDetails(
              'high_importance_channel',
              'High Importance Notifications',
              importance: Importance.max,
              priority: Priority.high,
              icon: '@mipmap/ic_launcher',
            ),
          ),
        );
      }
    });

    // 4. Update Token
    await updateToken();
  }

  static Future<void> updateToken() async {
    try {
      print("[FCM DEBUG] Mulai mengambil token FCM...");
      String? token = await _firebaseMessaging.getToken().timeout(const Duration(seconds: 10), onTimeout: () {
        print("[FCM DEBUG] TIMEOUT saat mengambil token FCM!");
        return null;
      });

      if (token != null) {
        print("[FCM DEBUG] Berhasil dapat token: $token");
        await _sendTokenToBackend(token);
      } else {
        print("[FCM DEBUG] Token FCM bernilai NULL. (Bisa karena Google Play Services bermasalah atau emulator tidak support)");
      }

      // Listen to token refreshes
      _firebaseMessaging.onTokenRefresh.listen((newToken) async {
        print("[FCM DEBUG] Token refresh terdeteksi: $newToken");
        await _sendTokenToBackend(newToken);
      });
    } catch (e) {
      print("[FCM DEBUG] Error mendapatkan FCM token: $e");
    }
  }

  static Future<void> _sendTokenToBackend(String fcmToken) async {
    try {
      print("[FCM DEBUG] Mempersiapkan kirim token ke backend...");
      final authToken = AuthService.accessToken?.replaceAll('"', '').trim();
      if (authToken == null) {
        print("[FCM DEBUG] Gagal kirim: Auth Token (akses token user) bernilai NULL!");
        return;
      }

      final String gatewayUrl = "${dotenv.env['GATEWAY_URL']}/notifikasi/update-fcm";
      print("[FCM DEBUG] Mengirim ke: $gatewayUrl");
      
      final response = await http.post(
        Uri.parse(gatewayUrl),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $authToken',
        },
        body: jsonEncode({'fcm_token': fcmToken}),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        print("[FCM DEBUG] Sukses update FCM Token di backend!");
      } else {
        print("[FCM DEBUG] Gagal update di backend. Status: ${response.statusCode} - Body: ${response.body}");
      }
    } catch (e) {
      print("[FCM DEBUG] Exception saat mengirim token ke backend: $e");
    }
  }
}
