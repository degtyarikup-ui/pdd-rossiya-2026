import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:pdd_israel/core/constants/app_colors.dart';
import 'package:pdd_israel/core/constants/app_dimensions.dart';
import 'package:pdd_israel/core/utils/haptic_feedback.dart';
import 'package:pdd_israel/data/models/user_profile.dart';
import 'package:pdd_israel/data/services/auth_service.dart';
import 'package:pdd_israel/data/services/profile_photo.dart';
import 'package:pdd_israel/l10n/l10n.dart';
import 'package:pdd_israel/presentation/widgets/app_toast.dart';
import 'package:pdd_israel/presentation/widgets/user_avatar.dart';
import 'package:url_launcher/url_launcher.dart';

class ProfileModalSheet extends StatefulWidget {
  const ProfileModalSheet({
    super.key,
    required this.profile,
    this.pickPhoto = pickProfilePhoto,
  });

  final UserProfile profile;
  final Future<Uint8List?> Function() pickPhoto;

  static Future<void> show(BuildContext context, UserProfile profile) {
    HapticFeedbackHelper.tap();
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      backgroundColor: AppColors.of(context).cardBackground,
      builder: (_) => ProfileModalSheet(profile: profile),
    );
  }

  @override
  State<ProfileModalSheet> createState() => _ProfileModalSheetState();
}

class _ProfileModalSheetState extends State<ProfileModalSheet> {
  bool _editingName = false;
  final _account = AuthService.instance.accountRevision;
  late final _name = TextEditingController(text: widget.profile.name);
  late final _savedPhotoSource = widget.profile.photo?.isNotEmpty == true
      ? 'photo'
      : widget.profile.avatarUrl?.trim().isNotEmpty == true
      ? 'provider'
      : null;
  late final _initial = widget.profile.useDefaultAvatar
      ? 'default'
      : _savedPhotoSource ?? 'default';
  late String _avatar = _initial;
  Uint8List? _picked;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final bytes = await widget.pickPhoto();
      if (!mounted || bytes == null) return;
      _picked = bytes;
      _avatar = 'photo';
    } catch (_) {
      if (mounted) _error = context.l10n.profilePhotoError;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  bool get _newName => _name.text.trim() != widget.profile.name.trim();
  void _selectAvatar(String value) {
    FocusScope.of(context).unfocus();
    HapticFeedbackHelper.tap();
    setState(() {
      _avatar = value;
      _error = null;
      if (!_invalid) _editingName = false;
    });
  }

  bool get _newAvatar =>
      _avatar != _initial || (_avatar == 'photo' && _picked != null);
  bool get _invalid {
    if (!_newName) return false;
    final name = _name.text.trim();
    return name.runes.length > 30 ||
        RegExp(
          r'[\p{Cc}\p{Cs}\p{Zl}\p{Zp}\u202a-\u202e\u2066-\u2069<>]',
          unicode: true,
        ).hasMatch(name) ||
        !RegExp(r'[^\s\p{Cf}\p{M}]', unicode: true).hasMatch(name);
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    final saved = await AuthService.instance.editProfile(
      owner: widget.profile.id,
      accountRevision: _account,
      name: _newName ? _name.text.trim() : null,
      avatar: _newAvatar ? _avatar : null,
      photo: _picked,
    );
    if (!mounted) return;
    if (saved && ModalRoute.of(context)?.isCurrent == true) {
      HapticFeedbackHelper.success();
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _busy = false;
      _error = context.l10n.profileSaveError;
    });
  }

  String _getProviderName(AuthProviderType type) {
    switch (type) {
      case AuthProviderType.google:
        return appL10n.profileProviderGoogle;
      case AuthProviderType.apple:
        return 'Apple ID';
      case AuthProviderType.review:
        return appL10n.reviewAccount;
      case AuthProviderType.telegram:
        return 'Telegram';
    }
  }

  bool get _sameAccount =>
      _account == AuthService.instance.accountRevision &&
      widget.profile.id == AuthService.instance.currentUser?.id;

  Future<void> _handleSignOut(BuildContext context) async {
    if (!_sameAccount) return;
    HapticFeedbackHelper.tap();
    await AuthService.instance.signOut();
    if (context.mounted) {
      Navigator.of(context).pop();
      AppToast.show(
        context,
        appL10n.profileSignedOut,
        type: AppToastType.normal,
      );
    }
  }

  Future<void> _handleDeleteAccount(BuildContext context) async {
    HapticFeedbackHelper.error();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(appL10n.profileDeleteConfirmTitle),
        content: Text(appL10n.profileDeleteConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(appL10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFFED4621),
            ),
            child: Text(appL10n.profileDeleteConfirmAction),
          ),
        ],
      ),
    );

    if (confirmed == true && _sameAccount) {
      final deleted = await AuthService.instance.deleteAccount();
      final appleUrl = AuthService.instance.appleManualRevocationUrl;
      final applePending = AuthService.instance.appleRevocationPending;
      if (deleted && (appleUrl != null || applePending) && context.mounted) {
        await showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(appL10n.accountDeleted),
            content: Text(
              applePending
                  ? appL10n.profileAppleRevokePending
                  : appL10n.profileAppleRevokeInstructions,
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(appL10n.close),
              ),
              if (appleUrl != null)
                TextButton(
                  onPressed: () async {
                    await launchUrl(
                      appleUrl,
                      mode: LaunchMode.externalApplication,
                    );
                  },
                  child: Text(appL10n.profileAppleOpenSettings),
                ),
            ],
          ),
        );
      }
      if (context.mounted) {
        if (deleted) Navigator.of(context).pop();
        AppToast.show(
          context,
          deleted ? appL10n.accountDeleted : appL10n.accountDeleteFailed,
          type: deleted ? AppToastType.normal : AppToastType.error,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.l10n;
    final profile = widget.profile;
    final colors = AppColors.of(context);
    final changed = _newName || _newAvatar;
    final nameStyle = TextStyle(
      fontSize: 20,
      fontWeight: FontWeight.w700,
      color: colors.primaryText,
    );
    final photoSource = _picked == null ? _savedPhotoSource : 'photo';
    const spacing = 16.0;
    const padding = 3.0;
    const borderWidth = 2.5;
    Widget circle(
      String label,
      Widget child,
      VoidCallback onTap, {
      bool? selected,
    }) => Semantics(
      label: label,
      button: true,
      selected: selected,
      enabled: !_busy,
      onTap: _busy ? null : onTap,
      excludeSemantics: true,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: _busy ? null : onTap,
        child: Container(
          padding: const EdgeInsets.all(padding),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              width: borderWidth,
              color: selected == true ? colors.accent : Colors.transparent,
            ),
          ),
          child: child,
        ),
      ),
    );
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppDimensions.screenPadding,
            0,
            AppDimensions.screenPadding,
            20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 6),
              LayoutBuilder(
                builder: (context, constraints) {
                  final count = photoSource == null ? 2 : 3;
                  final width =
                      (constraints.maxWidth - spacing * (count - 1)) / count;
                  final size = (width - 2 * (padding + borderWidth)).clamp(
                    40.0,
                    76.0,
                  );
                  return Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    spacing: spacing,
                    children: [
                      if (photoSource != null)
                        circle(
                          photoSource == 'provider'
                              ? strings.profilePhotoProvider
                              : strings.avatarOwnPhoto,
                          UserAvatar(
                            size: size,
                            photo: photoSource == 'photo'
                                ? _picked ?? profile.photo
                                : null,
                            url: profile.avatarUrl?.trim(),
                            placeholder: ColoredBox(
                              color: colors.searchFieldFill,
                              child: Icon(
                                Icons.broken_image_outlined,
                                size: size * .45,
                                color: colors.secondaryText,
                              ),
                            ),
                          ),
                          () => _selectAvatar(photoSource),
                          selected: _avatar != 'default',
                        ),
                      circle(
                        strings.avatarCone,
                        UserAvatar(size: size, useDefault: true),
                        () => _selectAvatar('default'),
                        selected: _avatar == 'default',
                      ),
                      circle(
                        strings.profilePhotoPick,
                        CircleAvatar(
                          radius: size / 2,
                          backgroundColor: colors.accentSurface10,
                          child: SvgPicture.asset(
                            'assets/icons/auth/add_photo.svg',
                            key: const ValueKey('profile-add-photo'),
                            width: size * .48,
                            height: size * .48,
                            colorFilter: ColorFilter.mode(
                              colors.accent,
                              BlendMode.srcIn,
                            ),
                          ),
                        ),
                        _pick,
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 12),
              if (_editingName)
                TextField(
                  controller: _name,
                  enabled: !_busy,
                  autofocus: true,
                  textAlign: TextAlign.center,
                  style: nameStyle,
                  textInputAction: TextInputAction.done,
                  onChanged: (_) => setState(() => _error = null),
                  onSubmitted: (_) {
                    if (!_invalid) setState(() => _editingName = false);
                  },
                  decoration: InputDecoration(
                    hintText: strings.profileNickname,
                    errorText: _invalid ? strings.profileNicknameError : null,
                    errorMaxLines: 3,
                  ),
                )
              else
                Semantics(
                  button: true,
                  label: strings.profileNickname,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(
                      AppDimensions.smallRadius,
                    ),
                    onTap: _busy
                        ? null
                        : () {
                            _name.selection = TextSelection(
                              baseOffset: 0,
                              extentOffset: _name.text.length,
                            );
                            setState(() => _editingName = true);
                          },
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 44),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const SizedBox(width: 26),
                          Flexible(
                            child: Text(
                              _name.text.trim(),
                              style: nameStyle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(
                            Icons.edit_outlined,
                            size: 18,
                            color: colors.accent,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              SizedBox(height: _editingName ? 12 : 2),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Google includes a larger white safe area in its sign-in asset.
                  Transform.scale(
                    scale: profile.provider == AuthProviderType.google
                        ? 1.65
                        : 1,
                    child: SvgPicture.asset(
                      'assets/icons/auth/${profile.provider.name}.svg',
                      semanticsLabel: _getProviderName(profile.provider),
                      width: 17,
                      height: 17,
                      colorMapper: _ProviderColors(
                        colors.secondaryText,
                        colors.cardBackground,
                      ),
                    ),
                  ),
                  if (profile.email.isNotEmpty) ...[
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        profile.email,
                        textDirection: TextDirection.ltr,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          color: colors.secondaryText,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
              const SizedBox(height: 20),
              if (_editingName || changed) ...[
                Text(
                  strings.profileVisibility,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: colors.primaryText.withValues(alpha: .66),
                  ),
                ),
                const SizedBox(height: 14),
                ElevatedButton(
                  onPressed: _busy || !changed || _invalid ? null : _save,
                  child: _busy
                      ? const SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(strings.profileSave),
                ),
              ] else ...[
                Divider(height: 1, color: colors.divider),
                const SizedBox(height: 6),
                // Actions
                ListTile(
                  leading: Icon(
                    Icons.logout_rounded,
                    color: colors.primaryText,
                  ),
                  title: Text(
                    appL10n.profileSignOutAction,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: colors.primaryText,
                    ),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  onTap: _busy ? null : () => _handleSignOut(context),
                ),
                ListTile(
                  leading: const Icon(
                    Icons.delete_outline_rounded,
                    color: Color(0xFFED4621),
                  ),
                  title: Text(
                    appL10n.profileDeleteAccountAction,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFFED4621),
                    ),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  onTap: _busy ? null : () => _handleDeleteAccount(context),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Tint the existing sign-in SVGs without filling their white cutouts.
class _ProviderColors extends ColorMapper {
  const _ProviderColors(this.ink, this.background);

  final Color ink;
  final Color background;

  @override
  Color substitute(
    String? id,
    String elementName,
    String attributeName,
    Color color,
  ) {
    if (color == Colors.white) {
      return elementName == 'rect' ? Colors.transparent : background;
    }
    return ink;
  }

  @override
  bool operator ==(Object other) =>
      other is _ProviderColors &&
      ink == other.ink &&
      background == other.background;

  @override
  int get hashCode => Object.hash(ink, background);
}
