import 'dart:convert';
import 'dart:typed_data';

enum AuthProviderType { google, apple, yandex, telegram }

class UserProfile {
  final String id;
  final String providerName;
  final String? nickname;
  String get name => nickname ?? providerName;
  final String? avatarId;
  final Uint8List? photo;
  final int profileRevision;
  final String email;
  final String? avatarUrl;
  final bool useDefaultAvatar;
  final AuthProviderType provider;
  final DateTime createdAt;

  const UserProfile({
    required this.id,
    required String name,
    this.nickname,
    this.avatarId,
    this.photo,
    this.profileRevision = 0,
    required this.email,
    this.avatarUrl,
    this.useDefaultAvatar = false,
    required this.provider,
    required this.createdAt,
  }) : providerName = name;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': providerName,
      if (nickname != null) 'nickname': nickname,
      if (avatarId != null) 'avatarId': avatarId,
      if (photo != null) 'photo': base64Encode(photo!),
      if (profileRevision != 0) 'profileRevision': profileRevision,
      'email': email,
      'avatarUrl': avatarUrl,
      'useDefaultAvatar': useDefaultAvatar,
      'provider': provider.name,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory UserProfile.fromMap(Map<String, dynamic> map) {
    return UserProfile(
      id: map['id'] as String,
      name: map['name'] as String,
      nickname: map['nickname'] as String?,
      avatarId: map['avatarId'] as String?,
      photo: map['photo'] is String
          ? base64Decode(map['photo'] as String)
          : null,
      profileRevision: map['profileRevision'] as int? ?? 0,
      email: map['email'] as String,
      avatarUrl: map['avatarUrl'] as String?,
      useDefaultAvatar: map['useDefaultAvatar'] == true,
      provider: AuthProviderType.values.firstWhere(
        (p) => p.name == map['provider'],
        orElse: () => AuthProviderType.google,
      ),
      createdAt:
          DateTime.tryParse(map['createdAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  UserProfile withProfile({
    required bool useDefault,
    String? nickname,
    String? avatarId,
    Uint8List? photo,
    int revision = 0,
  }) => UserProfile(
    id: id,
    name: providerName,
    nickname: nickname,
    email: email,
    avatarUrl: avatarUrl,
    useDefaultAvatar: useDefault,
    avatarId: avatarId,
    photo: photo,
    profileRevision: revision,
    provider: provider,
    createdAt: createdAt,
  );

  String toJson() => jsonEncode(toMap());

  factory UserProfile.fromJson(String source) =>
      UserProfile.fromMap(jsonDecode(source) as Map<String, dynamic>);
}
