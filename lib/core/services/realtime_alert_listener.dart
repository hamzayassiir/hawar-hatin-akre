import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class RealtimeAlertListener {
  RealtimeAlertListener._();
  static final instance = RealtimeAlertListener._();

  final _notifications = FlutterLocalNotificationsPlugin();
  final List<StreamSubscription> _subs = [];
  bool _started = false;

  Future<void> start() async {
    if (_started) return;
    _started = true;

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    await _notifications.initialize(
      const InitializationSettings(android: androidInit),
    );

    final startTime = Timestamp.now();

    // ئاگادارکردنەوەی سەیدەلییەکان بۆ داواکاریی نوێی دەرمان
    _subs.add(
      FirebaseFirestore.instance
          .collection('medicine_requests')
          .where('createdAt', isGreaterThan: startTime)
          .snapshots()
          .listen((snap) async {
        final user = FirebaseAuth.instance.currentUser;
        if (user == null) return;
        for (final change in snap.docChanges) {
          if (change.type == DocumentChangeType.added) {
            final d = change.doc.data();
            await _show(
              'داواکاریی نوێی دەرمان 💊',
              '${d?['medicineName'] ?? 'دەرمان'} - ${d?['area'] ?? ''}',
            );
          }
        }
      }),
    );

    // ئاگادارکردنەوەی پەرستاران بۆ داواکاریی نوێی پەرستاری
    _subs.add(
      FirebaseFirestore.instance
          .collection('nurse_requests')
          .where('createdAt', isGreaterThan: startTime)
          .snapshots()
          .listen((snap) async {
        final user = FirebaseAuth.instance.currentUser;
        if (user == null) return;
        for (final change in snap.docChanges) {
          if (change.type == DocumentChangeType.added) {
            final d = change.doc.data();
            await _show(
              'داواکاریی پەرستاری ماڵەوە 🩺',
              '${d?['serviceType'] ?? ''} - ${d?['area'] ?? ''}',
            );
          }
        }
      }),
    );

    // ئاگادارکردنەوەی گشتی بۆ داواکاریی نوێی خوێن
    _subs.add(
      FirebaseFirestore.instance
          .collection('blood_requests')
          .where('createdAt', isGreaterThan: startTime)
          .snapshots()
          .listen((snap) async {
        for (final change in snap.docChanges) {
          if (change.type == DocumentChangeType.added) {
            final d = change.doc.data();
            await _show(
              'داواکاریی بەپەلەی خوێن (${d?['blood'] ?? ''}) 🩸',
              '${d?['hospital'] ?? ''} - ${d?['area'] ?? ''}',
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
    _started = false;
  }
}