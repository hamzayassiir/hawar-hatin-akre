import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'notification_service.dart';

class PushSenderService {
  PushSenderService._();

  // لێرە لینکەکە و کلیلە نهێنییەکەی Cloudflare Worker دابنێ
  static const String _workerUrl =
      'https://hawarhatin-push.hamzayassr6.workers.dev/';
  static const String _apiSecret = 'HawarAkre2026Secret99';

  static Future<void> _send({
    required String targetType,
    required String target,
    required String title,
    required String message,
    required String type,
    bool dataOnlyAndroid = false,
  }) async {
    try {
      final deviceId = await NotificationService.instance.getDeviceId();
      await http
          .post(
            Uri.parse(_workerUrl),
            headers: {
              'Content-Type': 'application/json',
              'x-api-key': _apiSecret,
            },
            body: jsonEncode({
              'targetType': targetType,
              'target': target,
              'title': title,
              'message': message,
              'senderDeviceId': deviceId,
              'type': type,
              'dataOnlyAndroid': dataOnlyAndroid,
            }),
          )
          .timeout(const Duration(seconds: 10));
    } catch (e) {
      debugPrint('PushSenderService error: $e');
    }
  }

  /// ١. ناردنی ئاگادارکردنەوەی داواکاریی خوێن بۆ هەموو خەڵکی ئاکرێ (بێ ئەوەی بۆ خۆت بگەڕێتەوە)
  static Future<void> sendBloodRequestAlert({
    required String bloodGroup,
    required String hospital,
    required String area,
  }) {
    return _send(
      targetType: 'topic',
      target: 'blood_alerts_akre',
      title: '🩸 داواکاریی بەپەلەی خوێن ($bloodGroup)',
      message: 'پێویستمان بە گرووپی $bloodGroup هەیە لە $hospital - $area',
      type: 'blood_request',
      dataOnlyAndroid: true,
    );
  }

  /// ٢. ناردنی ئاگادارکردنەوەی داواکاریی دەرمان بۆ هەموو سەیدەلییەکان
  static Future<void> sendMedicineRequestToPharmacies({
    required String medicineName,
    required String area,
  }) {
    return _send(
      targetType: 'topic',
      target: 'pharmacies_akre',
      title: '💊 داواکاریی نوێی دەرمان',
      message: '$medicineName • ناوچە: $area',
      type: 'medicine_request',
      dataOnlyAndroid: false,
    );
  }

  /// ٣. ئاگادارکردنەوەی خاوەن داواکاری کاتێک سەیدەلییە یان خوێنبەخش قبووڵی دەکات
  static Future<void> sendAcceptedAlertToRequester({
    required String requesterFcmToken,
    required String title,
    required String message,
  }) {
    final token = requesterFcmToken.trim();
    if (token.isEmpty) return Future.value();
    return _send(
      targetType: 'token',
      target: token,
      title: title,
      message: message,
      type: 'request_accepted',
      dataOnlyAndroid: false,
    );
  }
}