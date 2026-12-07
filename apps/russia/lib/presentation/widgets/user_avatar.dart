import 'package:flutter/material.dart';
import 'package:pdd_app/presentation/widgets/league_badge.dart';

/// One avatar presentation in profile and rankings, including network failures.
/// Leagues starting from Tier 3 award a metallic / ruby frame around the avatar.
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
    final avatar = ClipOval(
      child: useDefault || url?.isNotEmpty != true
          ? fallback()
          : Image.network(
              url!,
              fit: BoxFit.cover,
              cacheWidth: 192,
              errorBuilder: (_, _, _) => fallback(),
            ),
    );
    final tier = leagueTier;
    if (tier == null || tier < 3) {
      return SizedBox(width: size, height: size, child: avatar);
    }
    final style = LeagueStyle.of(tier);
    final borderWidth = tier >= 6 ? 2.5 : 2.0;
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(borderWidth),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [style.primary, style.secondary],
        ),
        boxShadow: tier >= 6
            ? [
                BoxShadow(
                  color: style.primary.withValues(alpha: 0.36),
                  blurRadius: 6,
                ),
              ]
            : null,
      ),
      child: avatar,
    );
  }
}
