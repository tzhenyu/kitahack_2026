import 'package:cloud_firestore/cloud_firestore.dart';

class ChildProfile {
  String? id;
  final String name;
  final DateTime? dob;
  final String? avatarUrl;
  final String? motherTongue;
  final List<String>? values;
  final Map<String, dynamic>? tripContext;
  final DateTime? createdAt;
  final bool? isActive;

  ChildProfile({
    this.id,
    required this.name,
    this.dob,
    this.avatarUrl,
    this.motherTongue,
    this.values,
    this.tripContext,
    this.createdAt,
    this.isActive,
  });

  factory ChildProfile.fromMap(Map<String, dynamic> map, String id) =>
      ChildProfile(
        id: id,
        name: map['name'] as String? ?? '',
        dob: _parseDateField(map['dob']),
        avatarUrl: map['avatar_url'] as String?,
        motherTongue: map['mother_tongue'] as String?,
        values: map['values'] == null
            ? null
            : List<String>.from(map['values'] as List),
        tripContext: map['trip_context'] as Map<String, dynamic>?,
        createdAt: _parseDateField(map['created_at']),
        isActive: map['is_active'] as bool?,
      );

  Map<String, dynamic> toMap() => {
    'name': name,
    if (dob != null) 'dob': Timestamp.fromDate(dob!),
    if (avatarUrl != null) 'avatar_url': avatarUrl,
    if (motherTongue != null) 'mother_tongue': motherTongue,
    if (values != null) 'values': values,
    if (tripContext != null) 'trip_context': tripContext,
    if (createdAt != null) 'created_at': Timestamp.fromDate(createdAt!),
    if (isActive != null) 'is_active': isActive,
  };

  static DateTime? _parseDateField(dynamic raw) {
    if (raw == null) return null;
    if (raw is Timestamp) return raw.toDate();
    if (raw is String) return DateTime.tryParse(raw);
    return null;
  }
}
