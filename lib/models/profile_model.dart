// lib/models/profile_model.dart
class ProfileModel {
  final String  id;
  final String  fullName;
  final String  phone;
  final String? avatarUrl;
  final String? linkedBankId;
  final bool    isAdmin;
  final DateTime createdAt;

  const ProfileModel({
    required this.id,
    required this.fullName,
    required this.phone,
    this.avatarUrl,
    this.linkedBankId,
    this.isAdmin = false,
    required this.createdAt,
  });

  String get firstName => fullName.split(' ').first;

  factory ProfileModel.fromJson(Map<String, dynamic> json) {
    return ProfileModel(
      id:           json['id'] as String,
      fullName:     json['full_name'] as String? ?? '',
      phone:        json['phone']      as String? ?? '',
      avatarUrl:    json['avatar_url'] as String?,
      linkedBankId: json['linked_bank_id'] as String?,
      isAdmin:      json['is_admin']   as bool?   ?? false,
      createdAt:    DateTime.parse(json['created_at'] as String),
    );
  }

  Map<String, dynamic> toJson() => {
    'id':             id,
    'full_name':      fullName,
    'phone':          phone,
    'avatar_url':     avatarUrl,
    'linked_bank_id': linkedBankId,
    'is_admin':       isAdmin,
    'created_at':     createdAt.toIso8601String(),
  };
}