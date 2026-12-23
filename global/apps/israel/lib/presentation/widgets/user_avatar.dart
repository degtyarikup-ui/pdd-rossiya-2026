import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:pdd_israel/data/models/user_profile.dart';

/// Единый круглый аватар в профиле и таблице рейтинга (без декоративных обводок).
class UserAvatar extends StatelessWidget {
  const UserAvatar({
    super.key,
    this.url,
    this.photo,
    this.placeholder,
    this.useDefault = false,
    this.size = 42,
    this.leagueTier,
  });
  UserAvatar.profile(UserProfile profile, {super.key, this.size = 42})
    : placeholder = null,
      url = profile.avatarUrl,
      photo = profile.photo,
      useDefault = profile.useDefaultAvatar,
      leagueTier = null;

  final Widget? placeholder;
  final Uint8List? photo;
  final String? url;
  final bool useDefault;
  final double size;
  final int? leagueTier;

  @override
  Widget build(BuildContext context) {
    Widget fallback() =>
        placeholder ??
        Image.asset(
          'assets/images/default_avatar.webp',
          fit: BoxFit.cover,
          cacheWidth: 192,
        );
    final ImageProvider? image = useDefault
        ? null
        : photo != null
        ? MemoryImage(photo!)
        : url?.isNotEmpty == true
        ? NetworkImage(url!)
        : null;
    return SizedBox(
      width: size,
      height: size,
      child: ClipOval(
        child: image == null
            ? fallback()
            : Image(
                image: ResizeImage.resizeIfNeeded(192, null, image),
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => fallback(),
              ),
      ),
    );
  }
}
