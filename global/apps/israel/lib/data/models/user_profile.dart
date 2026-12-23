import 'dart:convert';
import 'dart:typed_data';

enum AuthProviderType { google, apple, telegram, review }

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
        orElse: () =>
            throw const FormatException('Unsupported sign-in provider'),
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

  /// Restore only this account's profile. A newer reply can omit the photo
  /// bytes when the client has explicitly sent the same avatar identifier.
  UserProfile? withServerProfile(Object? settings) {
    if (settings is! Map<String, dynamic> || settings['id'] != id) return null;
    final revision = settings['revision'];
    if (revision is! int || revision < 1 || revision < profileRevision) {
      return null;
    }
    if (revision == profileRevision) return this;
    final avatarId = settings['avatarId'];
    final nickname = settings['nickname'];
    if ((avatarId != null && avatarId is! String) ||
        (nickname != null && nickname is! String)) {
      return null;
    }
    Uint8List? bytes;
    if (avatarId != null) {
      final photo = settings['photo'];
      if (photo is String && photo.length <= 175000) {
        try {
          bytes = base64Decode(photo);
        } on FormatException {
          return null;
        }
      } else if (avatarId == this.avatarId) {
        bytes = this.photo;
      }
      if (bytes == null || bytes.isEmpty || bytes.length > 128 * 1024) {
        return null;
      }
    }
    return withProfile(
      nickname: nickname as String?,
      useDefault: settings['useDefaultAvatar'] == true,
      avatarId: avatarId as String?,
      photo: bytes,
      revision: revision,
    );
  }

  String toJson() => jsonEncode(toMap());

  factory UserProfile.fromJson(String source) =>
      UserProfile.fromMap(jsonDecode(source) as Map<String, dynamic>);
}
