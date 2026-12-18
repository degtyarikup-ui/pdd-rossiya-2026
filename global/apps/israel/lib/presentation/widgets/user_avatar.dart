import 'package:flutter/material.dart';

/// Единый круглый аватар в профиле и таблице рейтинга (без декоративных обводок).
class UserAvatar extends StatelessWidget {
  const UserAvatar({
    super.key,
    this.url,
    this.useDefault = false,
    this.size = 42,
    this.leagueTier,
  });
  final String? url;
  final bool useDefault;
  final double size;
  final int? leagueTier;

  @override
  Widget build(BuildContext context) {
    Widget fallback() => Image.asset(
      'assets/images/default_avatar.webp',
      fit: BoxFit.cover,
      cacheWidth: 192,
    );
    return SizedBox(
      width: size,
      height: size,
      child: ClipOval(
        child: useDefault || url?.isNotEmpty != true
            ? fallback()
            : Image.network(
                url!,
                fit: BoxFit.cover,
                cacheWidth: 192,
                errorBuilder: (_, _, _) => fallback(),
              ),
      ),
    );
  }
}
