import 'package:flutter/material.dart';
import 'package:pdd_israel/core/constants/app_colors.dart';

class OnboardingHeading extends StatelessWidget {
  const OnboardingHeading({
    super.key,
    required this.title,
    required this.compact,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final small = compact || MediaQuery.textScalerOf(context).scale(16) > 20;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: TextStyle(
              fontSize: small ? 24 : 30,
              fontWeight: FontWeight.w800,
              height: 1.13,
              letterSpacing: -.5,
              color: colors.primaryText,
            ),
          ),
        ),
        if (subtitle case final text?) ...[
          SizedBox(height: small ? 6 : 10),
          Text(
            text,
            style: TextStyle(
              fontSize: small ? 14 : 16,
              height: 1.35,
              fontWeight: FontWeight.w500,
              color: colors.secondaryText,
            ),
          ),
        ],
      ],
    );
  }
}
