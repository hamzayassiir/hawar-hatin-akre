import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

class RequestStatusService {
  static final _db = FirebaseFirestore.instance;

  /// پاشەکەوتکردنی IDی داواکاریی بەکارهێنەر تا خۆی بتوانێت چاودێری بکات
  static Future<void> saveMyRequest(String collection, String docId) async {
    final prefs = await SharedPreferences.getInstance();
    final key = 'my_reqs_$collection';
    final list = prefs.getStringList(key) ?? [];
    if (!list.contains(docId)) {
      list.insert(0, docId);
      if (list.length > 20) list.removeLast();
      await prefs.setStringList(key, list);
    }
  }

  static Future<List<String>> getMyRequests(String collection) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList('my_reqs_$collection') ?? [];
  }

  /// قبووڵکردن و قفڵکردنی داواکاری بە شێوەی Transaction (کەسی تر ناتوانێت قبووڵی بکات)
  static Future<bool> acceptRequest({
    required String collection,
    required String docId,
    required String acceptedByName,
    required String acceptedByPhone,
  }) async {
    final ref = _db.collection(collection).doc(docId);

    return _db.runTransaction<bool>((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) return false;

      final data = snap.data() ?? {};
      final status = '${data['status'] ?? 'active'}';

      // ئەگەر پێشتر وەرگیرابێت یان تەواوبووبێت، ڕێگە نادات کەسی تر قبووڵی بکات
      if (status == 'accepted' || status == 'completed') {
        return false;
      }

      tx.update(ref, {
        'status': 'accepted',
        'acceptedByName': acceptedByName,
        'acceptedByPhone': acceptedByPhone,
        'acceptedAt': FieldValue.serverTimestamp(),
      });
      return true;
    });
  }

  /// گۆڕینی دۆخی داواکاری بۆ "تەواوبوو"
  static Future<void> markCompleted({
    required String collection,
    required String docId,
  }) async {
    await _db.collection(collection).doc(docId).update({
      'status': 'completed',
      'completedAt': FieldValue.serverTimestamp(),
    });
  }
}