import '../models/app_config.dart';
import '../services/firestore_service.dart';
import 'config_repository.dart';

class FirestoreConfigRepository implements ConfigRepository {
  final FirestoreService _firestoreService;

  FirestoreConfigRepository({required FirestoreService firestoreService})
      : _firestoreService = firestoreService;

  @override
  Future<AppConfig?> getAppConfig(String uid) =>
      _firestoreService.getAppConfig(uid);

  @override
  Future<void> setAppConfig(String uid, AppConfig config) =>
      _firestoreService.setAppConfig(uid, config);
}
