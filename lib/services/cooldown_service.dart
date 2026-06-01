import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class CooldownService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final Duration duration;

  CooldownService({this.duration = const Duration(minutes: 5)});

  String get _userId => FirebaseAuth.instance.currentUser?.uid ?? '';

  DocumentReference get _docRef =>
      _firestore.collection('cooldowns').doc(_userId);

  /// Kembalikan sisa cooldown. Null berarti boleh submit.
  Future<Duration?> getRemainingCooldown() async {
    if (_userId.isEmpty) return null;

    final doc = await _docRef.get();
    if (!doc.exists) return null;

    final data = doc.data() as Map<String, dynamic>?;
    if (data == null) return null;

    final lastReport = (data['lastReportAt'] as Timestamp?)?.toDate();
    if (lastReport == null) return null;

    final elapsed = DateTime.now().difference(lastReport);
    final remaining = duration - elapsed;

    return remaining > Duration.zero ? remaining : null;
  }

  /// Panggil setelah laporan berhasil disubmit.
  Future<void> recordSubmit() async {
    if (_userId.isEmpty) return;

    await _docRef.set({
      'lastReportAt': FieldValue.serverTimestamp(),
      'userId': _userId,
    }, SetOptions(merge: true));
  }

  /// Hanya untuk debug mode: reset cooldown user saat ini.
  Future<void> resetCooldown() async {
    if (_userId.isEmpty) return;

    await _docRef.delete();
  }

  /// Format sisa waktu jadi string yang user-friendly.
  String formatRemaining(Duration remaining) {
    final minutes = remaining.inMinutes;
    final seconds = remaining.inSeconds % 60;

    if (minutes > 0) {
      return '${minutes}m ${seconds}s';
    }
    return '${seconds}s';
  }
}