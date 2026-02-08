import 'package:cloud_firestore/cloud_firestore.dart';

class AppConfig {
  final String? lastMode;
  final DateTime? accountCreatedAt;
  final bool? isNewUser;

  AppConfig({this.lastMode, this.accountCreatedAt, this.isNewUser});

  factory AppConfig.fromMap(Map<String, dynamic>? map) {
    if (map == null) return AppConfig();
    final dynamic rawTs = map['account_created_at'];
    DateTime? parsed;
    if (rawTs == null) {
      parsed = null;
    } else if (rawTs is Timestamp) {
      parsed = rawTs.toDate();
    } else if (rawTs is String) {
      parsed = DateTime.tryParse(rawTs);
    }
    return AppConfig(
      lastMode: map['last_mode'] as String?,
      accountCreatedAt: parsed,
      isNewUser: map['is_new_user'] as bool?,
    );
  }

  Map<String, dynamic> toMap() => {
    if (lastMode != null) 'last_mode': lastMode,
    if (accountCreatedAt != null)
      'account_created_at': Timestamp.fromDate(accountCreatedAt!),
    if (isNewUser != null) 'is_new_user': isNewUser,
  };
}
