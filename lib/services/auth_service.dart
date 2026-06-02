import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  Future<UserCredential?> signInWithGoogle() async {
    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) return null;

      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;

      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final userCredential = await _auth.signInWithCredential(credential);
      final user = userCredential.user;

      if (user != null) {
        await ensureUserProfile(user);
      }

      return userCredential;
    } catch (e) {
      print('Error signing in: $e');
      return null;
    }
  }

  Future<void> ensureUserProfile(User user) async {
    final userRef = _firestore.collection('users').doc(user.uid);
    final snapshot = await userRef.get();

    final displayName = user.displayName?.trim().isNotEmpty == true
        ? user.displayName!.trim()
        : 'Anonim';

    final initials = _getInitials(displayName);

    if (!snapshot.exists) {
      await userRef.set({
        'user_id': user.uid,
        'display_name': displayName,
        'initials': initials,
        'radius_km': 5,
        'total_reports': 0,
        'consistent_reports': 0,
        'total_reports_with_comparison': 0,
        'consistency_rate': 0.0,
        'dominant_area': '',
        'last_report_at': null,
        'created_at': FieldValue.serverTimestamp(),
      });
      return;
    }

    await userRef.set({
      'user_id': user.uid,
      'display_name': displayName,
      'initials': initials,
    }, SetOptions(merge: true));
  }

  String _getInitials(String name) {
    final parts = name.trim().split(' ').where((e) => e.isNotEmpty).toList();

    if (parts.isEmpty) return 'AN';
    if (parts.length == 1) return parts.first[0].toUpperCase();

    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  Future<void> signOut() async {
    await _googleSignIn.signOut();
    await _auth.signOut();
  }
}