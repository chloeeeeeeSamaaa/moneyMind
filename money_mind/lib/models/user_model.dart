import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String uid;
  final String fullName;
  final String email;
  final String profileImage;
  final DateTime createdAt;
  final double totalSavings;
  final bool reminderEnabled;

  const UserModel({
    required this.uid,
    required this.fullName,
    required this.email,
    required this.profileImage,
    required this.createdAt,
    required this.totalSavings,
    required this.reminderEnabled,
  });

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      uid: map['uid'] as String? ?? '',
      fullName: map['fullName'] as String? ?? '',
      email: map['email'] as String? ?? '',
      profileImage: map['profileImage'] as String? ?? '',
      createdAt: map['createdAt'] is Timestamp
          ? (map['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
      totalSavings: (map['totalSavings'] as num?)?.toDouble() ?? 0.0,
      reminderEnabled: map['reminderEnabled'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'fullName': fullName,
      'email': email,
      'profileImage': profileImage,
      'createdAt': Timestamp.fromDate(createdAt),
      'totalSavings': totalSavings,
      'reminderEnabled': reminderEnabled,
    };
  }

  UserModel copyWith({
    String? uid,
    String? fullName,
    String? email,
    String? profileImage,
    DateTime? createdAt,
    double? totalSavings,
    bool? reminderEnabled,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      profileImage: profileImage ?? this.profileImage,
      createdAt: createdAt ?? this.createdAt,
      totalSavings: totalSavings ?? this.totalSavings,
      reminderEnabled: reminderEnabled ?? this.reminderEnabled,
    );
  }

  @override
  String toString() => 'UserModel(uid: $uid, fullName: $fullName)';
}