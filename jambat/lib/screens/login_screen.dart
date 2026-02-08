import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../view_models/login_view_model.dart';
import '../services/logger_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkAutoLogin();
    });
  }

  void _checkAutoLogin() async {
    final viewModel = context.read<LoginViewModel>();
    if (viewModel.authRepository.currentUser != null) {
      Logger.info('Auto-login detected, identifying persona...');
      try {
        _onSignInSuccess(context);
      } catch (e) {
        viewModel.setLoading(false);
      }
    } else {
      viewModel.setLoading(false);
    }
  }

  void _onSignInSuccess(BuildContext context) async {
    final viewModel = context.read<LoginViewModel>();
    try {
      final route = await viewModel.getNextRoute();
      if (!context.mounted) return;
      Navigator.pushReplacementNamed(context, route);
    } catch (e) {
      if (context.mounted) {
        viewModel.setLoading(false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error restoring session: $e')));
      }
    }
  }

  void _signInWithGoogle() async {
    final viewModel = context.read<LoginViewModel>();
    final success = await viewModel.signInWithGoogle();
    if (success && mounted) {
      _onSignInSuccess(context);
    } else if (mounted && viewModel.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Login failed: ${viewModel.errorMessage}')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Login')),
      body: Consumer<LoginViewModel>(
        builder: (context, viewModel, child) {
          if (viewModel.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          return Center(
            child: ElevatedButton.icon(
              onPressed: _signInWithGoogle,
              icon: const Icon(Icons.login),
              label: const Text('Sign in with Google'),
            ),
          );
        },
      ),
    );
  }
}
