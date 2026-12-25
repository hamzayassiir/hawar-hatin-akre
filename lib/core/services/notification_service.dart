import 'dart:convert';
import 'dart:math';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import '../../firebase_options.dart';

typedef _JsonMap = Map<String, dynamic>;

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  if (message.notification == null && message.data.isNotEmpty) {
    final prefs = await SharedPreferences.getInstance();
    final myDeviceId = prefs.getString('hawar_device_id') ?? '';
    final senderDeviceId = '${message.data['senderDeviceId'] ?? ''}';
    if (senderDeviceId.isNotEmpty && senderDeviceId == myDeviceId) {
      return;
    }

    final title = '${message.data['title'] ?? ''}'.trim();
    final body = '${message.data['body'] ?? ''}'.trim();
    if (title.isEmpty && body.isEmpty) return;

    final local = FlutterLocalNotificationsPlugin();
    const initSettings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(),
    );
    await local.initialize(initSettings);

    await local.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title.isEmpty ? 'هاوار هاتن - ئاکرێ' : title,
      body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          NotificationService.emergencyChannelId,
          'ئاگادارکردنەوەی فریاکەوتن و خوێن',
          importance: Importance.max,
          priority: Priority.high,
          playSound: true,
          enableVibration: true,
          visibility: NotificationVisibility.public,
          icon: '@mipmap/ic_launcher',
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
          interruptionLevel: InterruptionLevel.timeSensitive,
        ),
      ),
    );
  }
}

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  static const String emergencyChannelId = 'hawarhatin_emergency_channel';
  static const String reminderChannelId =
      'hawarhatin_medicine_reminder_channel';
  static const String _deviceIdKey = 'hawar_device_id';

  final FirebaseMessaging _fcm = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();
  bool _tzReady = false;

  FlutterLocalNotificationsPlugin get plugin => _local;

  static const AndroidNotificationChannel _emergencyChannel =
      AndroidNotificationChannel(
    emergencyChannelId,
    'ئاگادارکردنەوەی فریاکەوتن و خوێن',
    description: 'نۆتیفیکەیشنی بەپەلەی SOS و داواکاریی خوێن لە ئاکرێ',
    importance: Importance.max,
    playSound: true,
    enableVibration: true,
  );

  static const AndroidNotificationChannel _reminderChannel =
      AndroidNotificationChannel(
    reminderChannelId,
    'بیرخەرەوەی خواردنی حەب و دەرمان',
    description: 'ئاگادارکردنەوەی ڕۆژانە بۆ کاتی خواردنی دەرمانەکانت',
    importance: Importance.max,
    playSound: true,
    enableVibration: true,
  );

  void _ensureTimezone() {
    if (_tzReady) return;
    tz_data.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Baghdad'));
    _tzReady = true;
  }

  Future<String> getDeviceId() async {
    final prefs = await SharedPreferences.getInstance();
    final existing = prefs.getString(_deviceIdKey);
    if (existing != null && existing.isNotEmpty) return existing;

    final rand = Random.secure();
    final id =
        'dev_${DateTime.now().millisecondsSinceEpoch}_${rand.nextInt(999999)}';
    await prefs.setString(_deviceIdKey, id);
    return id;
  }

  Future<String?> getFcmToken() async {
    try {
      // ignore: deprecated_member_use
      return await _fcm.getToken();
    } catch (_) {
      return null;
    }
  }

  Future<void> init() async {
    await getDeviceId();

    await _fcm.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      criticalAlert: true,
    );

    if (kIsWeb) return;

    _ensureTimezone();

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _local.initialize(initSettings);

    final androidPlugin = _local.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.createNotificationChannel(_emergencyChannel);
    await androidPlugin?.createNotificationChannel(_reminderChannel);
    await androidPlugin?.requestNotificationsPermission();
    await androidPlugin?.requestExactAlarmsPermission();

    await _fcm.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );

    FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
      final myDeviceId = await getDeviceId();
      final senderDeviceId = '${message.data['senderDeviceId'] ?? ''}';
      if (senderDeviceId.isNotEmpty && senderDeviceId == myDeviceId) {
        return;
      }

      final title =
          message.notification?.title ?? '${message.data['title'] ?? ''}'.trim();
      final body =
          message.notification?.body ?? '${message.data['body'] ?? ''}'.trim();
      if (title.isEmpty && body.isEmpty) return;

      await showLocalAlert(
        title: title.isEmpty ? 'هاوار هاتن - ئاکرێ' : title,
        body: body,
      );
    });

    await _fcm.subscribeToTopic('akre_all');
    await _fcm.subscribeToTopic('blood_alerts_akre');

    final prefs = await SharedPreferences.getInstance();
    final savedBlood = prefs.getString('med_blood');
    if (savedBlood != null && savedBlood.isNotEmpty) {
      await subscribeToBloodGroup(savedBlood);
    }

    if (prefs.getBool('is_pharmacy_subscribed') == true) {
      await _fcm.subscribeToTopic('pharmacies_akre');
    }

    await rescheduleAllSavedReminders();
  }

  Future<void> showLocalAlert({
    required String title,
    required String body,
    bool isReminder = false,
  }) async {
    if (kIsWeb) return;
    final channel = isReminder ? _reminderChannel : _emergencyChannel;

    await _local.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          channel.id,
          channel.name,
          channelDescription: channel.description,
          importance: Importance.max,
          priority: Priority.high,
          playSound: true,
          enableVibration: true,
          visibility: NotificationVisibility.public,
          category: isReminder
              ? AndroidNotificationCategory.reminder
              : AndroidNotificationCategory.alarm,
          ticker: 'هاوار هاتن',
          icon: '@mipmap/ic_launcher',
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
          interruptionLevel: InterruptionLevel.timeSensitive,
        ),
      ),
    );
  }

  Future<void> scheduleDailyMedicineReminder({
    required int id,
    required String medicineName,
    required String dose,
    required int hour,
    required int minute,
    String title = 'کاتی خواردنی دەرمانە 💊',
  }) async {
    if (kIsWeb) return;
    _ensureTimezone();

    final androidPlugin = _local.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.requestNotificationsPermission();
    await androidPlugin?.requestExactAlarmsPermission();

    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (!scheduled.isAfter(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }

    final body = dose.trim().isEmpty ? medicineName : '$medicineName • $dose';

    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        _reminderChannel.id,
        _reminderChannel.name,
        channelDescription: _reminderChannel.description,
        importance: Importance.max,
        priority: Priority.high,
        playSound: true,
        enableVibration: true,
        visibility: NotificationVisibility.public,
        category: AndroidNotificationCategory.reminder,
        icon: '@mipmap/ic_launcher',
      ),
      iOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
        interruptionLevel: InterruptionLevel.timeSensitive,
      ),
    );

    try {
      await _local.zonedSchedule(
        id,
        title,
        body,
        scheduled,
        details,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    } catch (_) {
      await _local.zonedSchedule(
        id,
        title,
        body,
        scheduled,
        details,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    }
  }

  Future<void> cancelMedicineReminder(int id) async {
    if (kIsWeb) return;
    await _local.cancel(id);
  }

  Future<void> rescheduleAllSavedReminders() async {
    if (kIsWeb) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('medicine_reminders');
      if (raw == null || raw.isEmpty) return;

      final rawList = jsonDecode(raw) as List;
      final List<_JsonMap> list = [];
      for (final e in rawList) {
        list.add(_JsonMap.from(e as Map));
      }

      bool changed = false;

      for (int i = 0; i < list.length; i++) {
        final item = list[i];
        int? id = (item['id'] as num?)?.toInt();
        if (id == null) {
          id = 50000 + i;
          item['id'] = id;
          changed = true;
        }
        if (item['enabled'] == true) {
          await scheduleDailyMedicineReminder(
            id: id,
            medicineName: '${item['name'] ?? ''}',
            dose: '${item['dose'] ?? ''}',
            hour: (item['hour'] as num?)?.toInt() ?? 8,
            minute: (item['minute'] as num?)?.toInt() ?? 0,
          );
        }
      }

      if (changed) {
        await prefs.setString('medicine_reminders', jsonEncode(list));
      }
    } catch (_) {}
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

  Future<void> setPharmacySubscription(bool isPharmacy) async {
    if (kIsWeb) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('is_pharmacy_subscribed', isPharmacy);
    if (isPharmacy) {
      await _fcm.subscribeToTopic('pharmacies_akre');
    } else {
      await _fcm.unsubscribeFromTopic('pharmacies_akre');
    }
  }
}