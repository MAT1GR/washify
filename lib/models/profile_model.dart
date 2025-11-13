// lib/models/profile_model.dart
class Profile {
  final String id;
  final String email;
  final String role;
  final String? fullName;
  final String? avatarUrl;

  Profile({
    required this.id,
    required this.email,
    required this.role,
    this.fullName,
    this.avatarUrl,
  });

  factory Profile.fromJson(Map<String, dynamic> json) {
    return Profile(
      id: json['id'] as String,
      email: json['email'] as String,
      role: json['role'] as String,
      fullName: json['full_name'] as String?,
      avatarUrl: json['avatar_url'] as String?,
    );
  }
}