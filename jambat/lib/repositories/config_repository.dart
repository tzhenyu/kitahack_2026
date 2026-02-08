import '../models/app_config.dart';

abstract class ConfigRepository {
  Future<AppConfig?> getAppConfig(String uid);
  Future<void> setAppConfig(String uid, AppConfig config);
}
