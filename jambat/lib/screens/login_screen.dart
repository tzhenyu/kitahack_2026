import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../models/app_config.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final AuthService _auth = AuthService();
  bool _loading = false;

  void _signIn() async {
    setState(() => _loading = true);
    try {
      final cred = await _auth.signInWithGoogle();
      if (cred != null) {
        final user = _auth.currentUser;
        if (user == null) return;
        final fs = FirestoreService();
        // fetch existing config
        final cfg = await fs.getAppConfig(user.uid);
        if (cfg == null) {
          // new user: create default config and send to onboarding
          final newCfg = AppConfig(
            lastMode: 'parent',
            isNewUser: true,
            accountCreatedAt: null,
          );
          await fs.setAppConfig(user.uid, newCfg);
          if (!mounted) return;
          Navigator.pushReplacementNamed(context, '/onboarding');
          return;
        }

        // existing user: branch on lastMode
        final mode = cfg.lastMode ?? 'parent';
        // update last_mode to the mode we're about to enter
        await fs.setAppConfig(
          user.uid,
          AppConfig(
            lastMode: mode,
            isNewUser: cfg.isNewUser,
            accountCreatedAt: cfg.accountCreatedAt,
          ),
        );
        if (!mounted) return;
        if (mode == 'child') {
          Navigator.pushReplacementNamed(context, '/select_child');
        } else {
          Navigator.pushReplacementNamed(context, '/parent');
        }
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Sign-in failed: $e')));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Login')),
      body: Center(
        child: _loading
            ? const CircularProgressIndicator()
            : ElevatedButton.icon(
                onPressed: _signIn,
                icon: const Icon(Icons.login),
                label: const Text('Sign in with Google'),
              ),
      ),
    );
  }
}
