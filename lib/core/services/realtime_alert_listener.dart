import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:hawarhatin_akre/core/widgets/request_status_badge.dart';
import 'request_status_service.dart';


class RealtimeAlertListener {
  RealtimeAlertListener._();
  static final instance = RealtimeAlertListener._();

  final _notifications = FlutterLocalNotificationsPlugin();
  final List<StreamSubscription> _subs = [];
  final Set<String> _notifiedAcceptedIds = {};
  bool _started = false;

  Future<void> start() async {
    if (_started || kIsWeb) return;
    _started = true;

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwinInit = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    await _notifications.initialize(
      const InitializationSettings(
        android: androidInit,
        iOS: darwinInit,
      ),
    );

    // ١. گوێگرتن لە داواکارییەکانی خوێن (داواکاریی نوێ بۆ هەمووان + قبووڵکردن بۆ خاوەن داواکاری)
    bool bloodFirst = true;
    _subs.add(
      FirebaseFirestore.instance
          .collection('blood_requests')
          .orderBy('createdAt', descending: true)
          .limit(15)
          .snapshots()
          .listen((snap) async {
        if (bloodFirst) {
          bloodFirst = false;
          return;
        }
        final myReqs =
            await RequestStatusService.getMyRequests('blood_requests');

        for (final change in snap.docChanges) {
          final d = change.doc.data();
          if (d == null) continue;

          if (change.type == DocumentChangeType.added) {
            await _show(
              '🩸 داواکاریی بەپەلەی خوێن (${d['blood'] ?? ''})',
              'پێویستمان بە گرووپی ${d['blood'] ?? ''} هەیە لە ${d['hospital'] ?? ''} - ${d['area'] ?? ''}',
            );
          } else if (change.type == DocumentChangeType.modified &&
              d['status'] == 'accepted' &&
              myReqs.contains(change.doc.id) &&
              _notifiedAcceptedIds.add('blood_${change.doc.id}')) {
            final name = '${d['acceptedByName'] ?? 'خوێنبەخش'}';
            final phone = '${d['acceptedByPhone'] ?? ''}';
            await _show(
              '✅ داواکاریی خوێنەکەت وەرگیرا!',
              '$name داواکارییەکەی قبووڵ کرد • مۆبایل: $phone',
            );
          }
        }
      }),
    );

    // ٢. گوێگرتن لە داواکارییەکانی دەرمان (بۆ سەیدەلییەکان + گەیشتنی ژمارەی سەیدەلیە بۆ خاوەن داواکاری)
    bool medFirst = true;
    _subs.add(
      FirebaseFirestore.instance
          .collection('medicine_requests')
          .orderBy('createdAt', descending: true)
          .limit(15)
          .snapshots()
          .listen((snap) async {
        if (medFirst) {
          medFirst = false;
          return;
        }
        final user = FirebaseAuth.instance.currentUser;
        final myReqs =
            await RequestStatusService.getMyRequests('medicine_requests');

        for (final change in snap.docChanges) {
          final d = change.doc.data();
          if (d == null) continue;

          if (change.type == DocumentChangeType.added && user != null) {
            await _show(
              '💊 داواکاریی نوێی دەرمان',
              '${d['medicineName'] ?? 'دەرمان'} - ${d['area'] ?? ''}',
            );
          } else if (change.type == DocumentChangeType.modified &&
              d['status'] == 'accepted' &&
              myReqs.contains(change.doc.id) &&
              _notifiedAcceptedIds.add('med_${change.doc.id}')) {
            final phName =
                '${d['acceptedByPharmacy'] ?? d['acceptedByName'] ?? 'سەیدەلیە'}';
            final phPhone =
                '${d['pharmacyPhone'] ?? d['acceptedByPhone'] ?? ''}';
            await _show(
              '✅ داواکاریی دەرمانەکەت وەرگیرا!',
              'سەیدەلیەی $phName قبووڵی کرد • مۆبایل: $phPhone',
            );
          }
        }
      }),
    );

    // ٣. ئاگادارکردنەوەی پەرستاران بۆ داواکاریی نوێی پەرستاری
    bool nurseFirst = true;
    _subs.add(
      FirebaseFirestore.instance
          .collection('nurse_requests')
          .orderBy('createdAt', descending: true)
          .limit(10)
          .snapshots()
          .listen((snap) async {
        if (nurseFirst) {
          nurseFirst = false;
          return;
        }
        final user = FirebaseAuth.instance.currentUser;
        if (user == null) return;
        for (final change in snap.docChanges) {
          if (change.type == DocumentChangeType.added) {
            final d = change.doc.data();
            await _show(
              '🩺 داواکاریی پەرستاری ماڵەوە',
              '${d?['serviceType'] ?? ''} - ${d?['area'] ?? ''}',
            );
          }
        }
      }),
    );
  }

  Future<void> _show(String title, String body) async {
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'hawarhatin_alerts',
        'ئاگادارکردنەوەکانی هاوار هاتن',
        importance: Importance.max,
        priority: Priority.high,
        playSound: true,
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );
    await _notifications.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      details,
    );
  }

  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    _subs.clear();
    _notifiedAcceptedIds.clear();
    _started = false;
  }
}