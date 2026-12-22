import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

class RequestStatusService {
  RequestStatusService._();

  static String _prefsKey(String collection) => 'my_reqs_$collection';

  static Future<void> saveMyRequest(String collection, String docId) async {
    final prefs = await SharedPreferences.getInstance();
    final key = _prefsKey(collection);
    final existing = prefs.getStringList(key) ?? <String>[];
    if (!existing.contains(docId)) {
      existing.add(docId);
      await prefs.setStringList(key, existing);
    }
  }

  static Future<List<String>> getMyRequests(String collection) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_prefsKey(collection)) ?? <String>[];
  }

  static Future<bool> acceptRequest({
    required String collection,
    required String docId,
    required String acceptedByName,
    required String acceptedByPhone,
    String? acceptedByPharmacy,
    String? pharmacyPhone,
    double? pharmacyLat,
    double? pharmacyLng,
    String? pharmacyAddress,
    String? pharmacyMapUrl,
    String? priceNote,
  }) async {
    final ref = FirebaseFirestore.instance.collection(collection).doc(docId);

    return FirebaseFirestore.instance.runTransaction<bool>((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) return false;

      final data = snap.data() ?? <String, dynamic>{};
      final currentStatus = '${data['status'] ?? 'active'}';
      if (currentStatus == 'accepted' || currentStatus == 'completed') {
        return false;
      }

      final payload = <String, dynamic>{
        'status': 'accepted',
        'acceptedByName': acceptedByName,
        'acceptedByPhone': acceptedByPhone,
        'acceptedAt': FieldValue.serverTimestamp(),
      };

      if (acceptedByPharmacy != null && acceptedByPharmacy.isNotEmpty) {
        payload['acceptedByPharmacy'] = acceptedByPharmacy;
      }
      if (pharmacyPhone != null && pharmacyPhone.isNotEmpty) {
        payload['pharmacyPhone'] = pharmacyPhone;
      }
      if (pharmacyLat != null && pharmacyLng != null) {
        payload['pharmacyLat'] = pharmacyLat;
        payload['pharmacyLng'] = pharmacyLng;
      }
      if (pharmacyAddress != null && pharmacyAddress.isNotEmpty) {
        payload['pharmacyAddress'] = pharmacyAddress;
      }
      if (pharmacyMapUrl != null && pharmacyMapUrl.isNotEmpty) {
        payload['pharmacyMapUrl'] = pharmacyMapUrl;
      }
      if (priceNote != null && priceNote.isNotEmpty) {
        payload['priceNote'] = priceNote;
      }

      tx.update(ref, payload);
      return true;
    });
  }

  static Future<void> markCompleted({
    required String collection,
    required String docId,
  }) async {
    await FirebaseFirestore.instance.collection(collection).doc(docId).update({
      'status': 'completed',
      'completedAt': FieldValue.serverTimestamp(),
    });
  }
}