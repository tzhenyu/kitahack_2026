import 'package:flutter/material.dart';
import '../repositories/auth_repository.dart';
import '../repositories/config_repository.dart';
import '../services/pin_service.dart';
import '../models/app_config.dart';

class SettingsViewModel extends ChangeNotifier {
  final AuthRepository authRepository;
  final ConfigRepository configRepository;
  final PinService _pinService = PinService();

  SettingsViewModel({
    required this.authRepository,
    required this.configRepository,
  });

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  Future<bool> validatePin(String pin) async {
    _setLoading(true);
    _errorMessage = null;
    try {
      // 1. Check local secure storage
      var ok = await _pinService.validatePin(pin);

      // 2. If not ok locally, check Firestore (handles new device scenario)
      if (!ok) {
        final user = authRepository.currentUser;
        if (user != null) {
          final cfg = await configRepository.getAppConfig(user.uid);
          final hashedInput = _pinService.createHash(pin);
          if (cfg?.parentPin == hashedInput) {
            ok = true;
            // Sync to local for future offline use
            await _pinService.setPin(pin);
          }
        }
      }

      if (ok) {
        await _updateLastMode('parent');
        return true;
      } else {
        _errorMessage = 'Incorrect PIN';
        return false;
      }
    } catch (e) {
      _errorMessage = e.toString();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> setupPin(String pin) async {
    _setLoading(true);
    try {
      await _pinService.setPin(pin);
      final user = authRepository.currentUser;
      if (user != null) {
        final hashed = await _pinService.getStoredHash();
        final cfg = await configRepository.getAppConfig(user.uid);
        await configRepository.setAppConfig(
          user.uid,
          AppConfig(
            lastMode: 'parent',
            isNewUser: cfg?.isNewUser,
            accountCreatedAt: cfg?.accountCreatedAt,
            parentPin: hashed,
          ),
        );
      }
    } finally {
      _setLoading(false);
    }
  }

  Future<void> _updateLastMode(String mode) async {
    final user = authRepository.currentUser;
    if (user == null) return;
    final cfg = await configRepository.getAppConfig(user.uid);
    await configRepository.setAppConfig(
      user.uid,
      AppConfig(
        lastMode: mode,
        isNewUser: cfg?.isNewUser,
        accountCreatedAt: cfg?.accountCreatedAt,
      ),
    );
  }

  Future<void> switchToChildMode() async {
    await _updateLastMode('child');
  }

  Future<bool> hasPin() async {
    final localHas = await _pinService.hasPin();
    if (localHas) return true;

    final user = authRepository.currentUser;
    if (user != null) {
      final cfg = await configRepository.getAppConfig(user.uid);
      return cfg?.parentPin != null;
    }
    return false;
  }
}
