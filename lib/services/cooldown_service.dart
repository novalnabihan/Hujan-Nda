import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class CooldownService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final Duration duration;

  CooldownService({this.duration = const Duration(minutes: 30)});

  String get _userId => FirebaseAuth.instance.currentUser?.uid ?? '';

  DocumentReference<Map<String, dynamic>> get _userRef =>
      _firestore.collection('users').doc(_userId);

  Future<Duration?> getRemainingCooldown() async {
    if (_userId.isEmpty) return null;

    final doc = await _userRef.get();
    if (!doc.exists) return null;

    final data = doc.data();
    if (data == null) return null;

    final lastReportRaw = data['last_report_at'];
    final lastReport = lastReportRaw is Timestamp ? lastReportRaw.toDate() : null;
    if (lastReport == null) return null;

    final elapsed = DateTime.now().difference(lastReport);
    final remaining = duration - elapsed;

    return remaining > Duration.zero ? remaining : null;
  }

  Future<void> recordSubmit() async {
    if (_userId.isEmpty) return;

    await _userRef.set({
      'user_id': _userId,
      'last_report_at': Timestamp.fromDate(DateTime.now()),
    }, SetOptions(merge: true));
  }

  Future<void> resetCooldown() async {
    if (_userId.isEmpty) return;

    await _userRef.set({
      'user_id': _userId,
      'last_report_at': null,
    }, SetOptions(merge: true));
  }

  String formatRemaining(Duration remaining) {
    final minutes = remaining.inMinutes;
    final seconds = remaining.inSeconds % 60;

    if (minutes > 0) {
      return '${minutes}m ${seconds}s';
    }
    return '${seconds}s';
  }
}