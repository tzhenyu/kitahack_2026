import 'package:firebase_auth/firebase_auth.dart';

abstract class AuthRepository {
  User? get currentUser;
  Future<UserCredential?> signInWithGoogle();
  Future<void> signOut();
}
