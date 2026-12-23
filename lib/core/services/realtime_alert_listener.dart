import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'notification_service.dart';
import 'request_status_service.dart';

class RealtimeAlertListener {
  RealtimeAlertListener._();
  static final instance = RealtimeAlertListener._();

  final List<StreamSubscription> _subs = [];
  final Set<String> _ownDocIds = {};
  final Set<String> _notifiedAddedIds = {};
  final Set<String> _notifiedAcceptedIds = {};
  bool _started = false;

  Future<void> start() async {
    if (_started || kIsWeb) return;
    _started = true;

    final myDeviceId = await NotificationService.instance.getDeviceId();

    // ١. گوێگرتن لە داواکارییەکانی خوێن (تەنها بۆ کەسانی تر + قبووڵکردن بۆ خاوەن داواکاری)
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
          final docId = change.doc.id;
          final d = change.doc.data();
          if (d == null) continue;

          final senderDeviceId = '${d['senderDeviceId'] ?? ''}';
          final isMine = change.doc.metadata.hasPendingWrites ||
              _ownDocIds.contains(docId) ||
              myReqs.contains(docId) ||
              (senderDeviceId.isNotEmpty && senderDeviceId == myDeviceId);

          if (change.type == DocumentChangeType.added) {
            if (isMine) {
              _ownDocIds.add(docId);
              continue;
            }
            if (!_notifiedAddedIds.add('blood_$docId')) continue;

            await NotificationService.instance.showLocalAlert(
              title: '🩸 داواکاریی بەپەلەی خوێن (${d['blood'] ?? ''})',
              body:
                  'پێویستمان بە گرووپی ${d['blood'] ?? ''} هەیە لە ${d['hospital'] ?? ''} - ${d['area'] ?? ''}',
            );
          } else if (change.type == DocumentChangeType.modified &&
              d['status'] == 'accepted' &&
              isMine &&
              _notifiedAcceptedIds.add('blood_$docId')) {
            final name = '${d['acceptedByName'] ?? 'خوێنبەخش'}';
            final phone = '${d['acceptedByPhone'] ?? ''}';
            await NotificationService.instance.showLocalAlert(
              title: '✅ داواکاریی خوێنەکەت وەرگیرا!',
              body: '$name داواکارییەکەی قبووڵ کرد • مۆبایل: $phone',
            );
          }
        }
      }),
    );

    // ٢. گوێگرتن لە داواکارییەکانی دەرمان (بۆ سەیدەلییەکان + گەیشتنی ناو و ژمارەی سەیدەلیە بۆ داواکار)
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
          final docId = change.doc.id;
          final d = change.doc.data();
          if (d == null) continue;

          final senderDeviceId = '${d['senderDeviceId'] ?? ''}';
          final isMine = change.doc.metadata.hasPendingWrites ||
              _ownDocIds.contains(docId) ||
              myReqs.contains(docId) ||
              (senderDeviceId.isNotEmpty && senderDeviceId == myDeviceId);

          if (change.type == DocumentChangeType.added) {
            if (isMine) {
              _ownDocIds.add(docId);
              continue;
            }
            if (user != null && _notifiedAddedIds.add('med_$docId')) {
              await NotificationService.instance.showLocalAlert(
                title: '💊 داواکاریی نوێی دەرمان',
                body: '${d['medicineName'] ?? 'دەرمان'} - ${d['area'] ?? ''}',
              );
            }
          } else if (change.type == DocumentChangeType.modified &&
              d['status'] == 'accepted' &&
              isMine &&
              _notifiedAcceptedIds.add('med_$docId')) {
            final phName =
                '${d['acceptedByPharmacy'] ?? d['acceptedByName'] ?? 'سەیدەلیە'}';
            final phPhone =
                '${d['pharmacyPhone'] ?? d['acceptedByPhone'] ?? ''}';
            await NotificationService.instance.showLocalAlert(
              title: '✅ داواکاریی دەرمانەکەت وەرگیرا!',
              body: 'سەیدەلیەی $phName قبووڵی کرد • مۆبایل: $phPhone',
            );
          }
        }
      }),
    );

    // ٣. ئاگادارکردنەوەی پەرستاران و قبووڵکردن بۆ خاوەن داواکاری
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
        final myReqs =
            await RequestStatusService.getMyRequests('nurse_requests');

        for (final change in snap.docChanges) {
          final docId = change.doc.id;
          final d = change.doc.data();
          if (d == null) continue;

          final senderDeviceId = '${d['senderDeviceId'] ?? ''}';
          final isMine = change.doc.metadata.hasPendingWrites ||
              _ownDocIds.contains(docId) ||
              myReqs.contains(docId) ||
              (senderDeviceId.isNotEmpty && senderDeviceId == myDeviceId);

          if (change.type == DocumentChangeType.added) {
            if (isMine) {
              _ownDocIds.add(docId);
              continue;
            }
            if (user != null && _notifiedAddedIds.add('nurse_$docId')) {
              await NotificationService.instance.showLocalAlert(
                title: '🩺 داواکاریی پەرستاری ماڵەوە',
                body: '${d['serviceType'] ?? ''} - ${d['area'] ?? ''}',
              );
            }
          } else if (change.type == DocumentChangeType.modified &&
              d['status'] == 'accepted' &&
              isMine &&
              _notifiedAcceptedIds.add('nurse_$docId')) {
            final name = '${d['acceptedByName'] ?? 'پەرستار'}';
            final phone = '${d['acceptedByPhone'] ?? ''}';
            await NotificationService.instance.showLocalAlert(
              title: '✅ داواکاریی پەرستارییەکەت وەرگیرا!',
              body: '$name داواکارییەکەی قبووڵ کرد • مۆبایل: $phone',
            );
          }
        }
      }),
    );
  }

  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    _subs.clear();
    _ownDocIds.clear();
    _notifiedAddedIds.clear();
    _notifiedAcceptedIds.clear();
    _started = false;
  }
}