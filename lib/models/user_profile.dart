import 'package:hive/hive.dart';

part 'user_profile.g.dart';

@HiveType(typeId: 3)
class UserProfile extends HiveObject {
  @HiveField(0)
  String name;

  @HiveField(1)
  String email;

  @HiveField(2)
  String phone;

  @HiveField(3)
  String? avatarPath;

  @HiveField(4)
  String language;

  UserProfile({
    required this.name,
    required this.email,
    required this.phone,
    this.avatarPath,
    required this.language,
  });

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'email': email,
      'phone': phone,
      'avatarPath': avatarPath,
      'language': language,
    };
  }

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      name: json['name'] ?? 'John Doe',
      email: json['email'] ?? 'john.doe@example.com',
      phone: json['phone'] ?? '+1 234 567 890',
      avatarPath: json['avatarPath'],
      language: json['language'] ?? 'English',
    );
  }

  UserProfile copyWith({
    String? name,
    String? email,
    String? phone,
    String? avatarPath,
    String? language,
  }) {
    return UserProfile(
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      avatarPath: avatarPath ?? this.avatarPath,
      language: language ?? this.language,
    );
  }
} 