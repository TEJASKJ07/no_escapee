import 'package:firebase_auth/firebase_auth.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  User? get currentUser => _auth.currentUser;

  Future<String> ensureSignedIn() async {
    final User? existing = _auth.currentUser;
    if (existing != null) return existing.uid;
    final UserCredential cred = await _auth.signInAnonymously();
    return cred.user!.uid;
  }
}
