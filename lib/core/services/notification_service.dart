import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../firebase_options.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
}

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FirebaseMessaging _fcm = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();

  static const AndroidNotificationChannel _emergencyChannel =
      AndroidNotificationChannel(
    'hawarhatin_emergency_channel',
    'ئاگادارکردنەوەی فریاکەوتن و خوێن',
    description: 'نۆتیفیکەیشنی بەپەلەی SOS و داواکاریی خوێن لە ئاکرێ',
    importance: Importance.max,
    playSound: true,
    enableVibration: true,
  );

  Future<void> init() async {
    // ١. داواکردنی مۆڵەتی نۆتیفیکەیشن لە بەکارهێنەر
    await _fcm.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      criticalAlert: true,
    );

    if (kIsWeb) return;

    // ٢. ڕێکخستنی نۆتیفیکەیشنی ناوخۆیی بۆ کاتی کراوەیی ئەپ
    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings();
    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _local.initialize(initSettings);

    final androidPlugin = _local.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.createNotificationChannel(_emergencyChannel);
    await androidPlugin?.requestNotificationsPermission();

    await _fcm.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );

    // ٣. گوێگرتن بۆ نۆتیفیکەیشن کاتێک ئەپەکە کراوەیە
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      final notification = message.notification;
      if (notification != null) {
        showLocalAlert(
          title: notification.title ?? 'هاوار هاتن - ئاکرێ',
          body: notification.body ?? '',
        );
      }
    });

    // ٤. بەشداربوونی خۆکار لە تۆپیکی گشتیی ئاکرێ و گرووپی خوێنی پاشەکەوتکراو
    await _fcm.subscribeToTopic('akre_all');
    final prefs = await SharedPreferences.getInstance();
    final savedBlood = prefs.getString('med_blood');
    if (savedBlood != null && savedBlood.isNotEmpty) {
      await subscribeToBloodGroup(savedBlood);
    }
  }

  Future<void> showLocalAlert({
    required String title,
    required String body,
  }) async {
    if (kIsWeb) return;
    await _local.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          _emergencyChannel.id,
          _emergencyChannel.name,
          channelDescription: _emergencyChannel.description,
          importance: Importance.max,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentSound: true,
        ),
      ),
    );
  }

  String _bloodToTopic(String bloodGroup) {
    final clean = bloodGroup.replaceAll('+', '_pos').replaceAll('-', '_neg');
    return 'blood_$clean';
  }

  Future<void> subscribeToBloodGroup(String newBlood) async {
    if (kIsWeb) return;
    final prefs = await SharedPreferences.getInstance();
    final oldBlood = prefs.getString('subscribed_blood_topic');
    final newTopic = _bloodToTopic(newBlood);

    if (oldBlood != null && oldBlood != newTopic) {
      await _fcm.unsubscribeFromTopic(oldBlood);
    }
    await _fcm.subscribeToTopic(newTopic);
    await prefs.setString('subscribed_blood_topic', newTopic);
  }

  Future<void> setAdminSubscription(bool isAdmin) async {
    if (kIsWeb) return;
    if (isAdmin) {
      await _fcm.subscribeToTopic('akre_admins');
    } else {
      await _fcm.unsubscribeFromTopic('akre_admins');
    }
  }
}