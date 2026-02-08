import 'package:firebase_auth/firebase_auth.dart';
import '../services/auth_service.dart';
import 'auth_repository.dart';

class FirebaseAuthRepository implements AuthRepository {
  final AuthService _authService = AuthService();

  @override
  User? get currentUser => _authService.currentUser;

  @override
  Future<UserCredential?> signInWithGoogle() => _authService.signInWithGoogle();

  @override
  Future<void> signOut() => _authService.signOut();
}
