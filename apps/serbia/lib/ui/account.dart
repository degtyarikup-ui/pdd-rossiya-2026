import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../auth.dart';
import '../progress_sync.dart';
import '../l10n/gen/serbia_strings.dart';
import 'theme.dart';

enum _AccountAction { signOut, delete }

class SerbiaAccountPanel extends StatelessWidget {
  const SerbiaAccountPanel({super.key, required this.auth, this.sync});

  final SerbiaAuth auth;
  final SerbiaProgressSync? sync;

  @override
  Widget build(BuildContext context) {
    final s = SerbiaStrings.of(context);
    return ListenableBuilder(
      listenable: auth,
      builder: (context, _) {
        final user = auth.user;
        if (user == null) {
          return Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                OutlinedButton.icon(
                  key: const ValueKey('serbia-google-sign-in'),
                  onPressed: auth.busy ? null : () => _signIn(context),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 48),
                    foregroundColor: context.colors.primaryText,
                  ),
                  icon: auth.busy
                      ? const SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : SvgPicture.asset(
                          'assets/images/google_sign_in.svg',
                          width: 32,
                          height: 32,
                          excludeFromSemantics: true,
                        ),
                  label: Text(
                    s.authContinueGoogle,
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  s.authRegisterHint,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          );
        }
        final name = user.name?.trim();
        final email = user.email?.trim();
        return Panel(
          padding: EdgeInsets.zero,
          child: ListTile(
            key: const ValueKey('serbia-manage-account'),
            enabled: !auth.busy,
            leading: CircleAvatar(
              backgroundColor: context.colors.lightAccent,
              foregroundColor: context.colors.accent,
              child: const Icon(Icons.person_rounded),
            ),
            title: Text(name?.isNotEmpty == true ? name! : s.authAccount),
            subtitle: Text(email?.isNotEmpty == true ? email! : s.authManage),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => _manage(context, user),
          ),
        );
      },
    );
  }

  Future<void> _signIn(BuildContext context) async {
    final result = await auth.signIn();
    if (!context.mounted) return;
    final s = SerbiaStrings.of(context);
    final message = switch (result) {
      SerbiaAuthResult.unavailable => s.authUnavailable,
      SerbiaAuthResult.failed => s.authFailed,
      _ => null,
    };
    if (message != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _manage(BuildContext context, SerbiaUser user) async {
    final s = SerbiaStrings.of(context);
    final action = await showModalBottomSheet<_AccountAction>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(s.authManage, style: Theme.of(sheet).textTheme.titleLarge),
              if (user.email?.isNotEmpty == true) Text(user.email!),
              const SizedBox(height: 8),
              Text(
                s.authLocalProgress,
                style: Theme.of(sheet).textTheme.bodySmall,
              ),
              if (sync case final progressSync?)
                ListenableBuilder(
                  listenable: progressSync,
                  builder: (context, _) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.cloud_sync_outlined),
                    title: Text(switch (progressSync.status) {
                      ProgressSyncStatus.working => s.syncWorking,
                      ProgressSyncStatus.pending => s.syncPending,
                      ProgressSyncStatus.complete => s.syncComplete,
                    }),
                    trailing: IconButton(
                      tooltip: s.syncRetry,
                      icon: const Icon(Icons.refresh),
                      onPressed:
                          progressSync.status == ProgressSyncStatus.working
                          ? null
                          : progressSync.syncNow,
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              ListTile(
                leading: const Icon(Icons.logout),
                title: Text(s.authSignOut),
                onTap: () => Navigator.pop(sheet, _AccountAction.signOut),
              ),
              ListTile(
                iconColor: sheet.scheme.error,
                textColor: sheet.scheme.error,
                leading: const Icon(Icons.delete_outline),
                title: Text(s.authDelete),
                onTap: () => Navigator.pop(sheet, _AccountAction.delete),
              ),
            ],
          ),
        ),
      ),
    );
    if (!context.mounted || action == null || auth.user?.id != user.id) return;
    if (action == _AccountAction.delete) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: Text(s.authDeleteConfirm),
          content: Text(s.authDeleteDetail),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: Text(s.cancel),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: dialog.scheme.error,
              ),
              onPressed: () => Navigator.pop(dialog, true),
              child: Text(s.authDelete),
            ),
          ],
        ),
      );
      if (!context.mounted || confirmed != true || auth.user?.id != user.id) {
        return;
      }
    }
    final result = action == _AccountAction.delete
        ? await auth.deleteAccount()
        : await auth.signOut();
    if (!context.mounted || result == SerbiaAuthResult.cancelled) return;
    final message = result == SerbiaAuthResult.success
        ? (action == _AccountAction.delete ? s.authDeleted : null)
        : s.authActionFailed;
    if (message != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }
  }
}
