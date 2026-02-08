import 'package:flutter/material.dart';
import '../repositories/auth_repository.dart';
import '../repositories/config_repository.dart';
import '../models/app_config.dart';
import '../services/logger_service.dart';

class LoginViewModel extends ChangeNotifier {
  final AuthRepository authRepository;
  final ConfigRepository configRepository;

  LoginViewModel({
    required this.authRepository,
    required this.configRepository,
  }) {
    // Start in loading state if we have a persistent user to prevent UI flicker
    if (authRepository.currentUser != null) {
      _isLoading = true;
    }
    _checkInitialState();
  }

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  void _checkInitialState() {
    if (authRepository.currentUser != null) {
      Logger.info(
        'LoginViewModel: Persistent user found: ${authRepository.currentUser?.email}',
      );
    } else {
      _isLoading = false;
    }
  }

  void setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  Future<bool> signInWithGoogle() async {
    _setLoading(true);
    _errorMessage = null;
    try {
      final cred = await authRepository.signInWithGoogle();
      if (cred != null) {
        Logger.success('Signed in: ${cred.user?.email}');
        return await _handlePostLogin();
      }
      return false;
    } catch (e, stack) {
      Logger.error('Login failed', e, stack);
      _errorMessage = e.toString();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> _handlePostLogin() async {
    final user = authRepository.currentUser;
    if (user == null) {
      Logger.warning('PostLogin: No user found');
      return false;
    }

    Logger.info('PostLogin: fetching config for ${user.uid}');
    final cfg = await configRepository.getAppConfig(user.uid);
    if (cfg == null) {
      Logger.info('PostLogin: Seeding default config for new user');
      final newCfg = AppConfig(
        lastMode: 'parent',
        isNewUser: true,
        accountCreatedAt: null,
      );
      await configRepository.setAppConfig(user.uid, newCfg);
      return true; // proceed to onboarding
    }

    Logger.info('PostLogin: Existing config found');
    return true;
  }

  // Helper to determine next route
  Future<String> getNextRoute() async {
    final user = authRepository.currentUser;
    if (user == null) return '/';

    Logger.info('Determining next route for ${user.uid}');
    final cfg = await configRepository.getAppConfig(user.uid);
    if (cfg == null || cfg.isNewUser == true) {
      Logger.info('Route: -> /onboarding');
      return '/onboarding';
    }

    final route = (cfg.lastMode == 'child') ? '/select_child' : '/parent';
    Logger.info('Route: -> $route');
    return route;
  }

  Future<void> signOut() async {
    _setLoading(true);
    try {
      await authRepository.signOut();
      Logger.success('Signed out successfully');
    } catch (e, stack) {
      Logger.error('Sign out failed', e, stack);
      _errorMessage = e.toString();
    } finally {
      _setLoading(false);
    }
  }
}
