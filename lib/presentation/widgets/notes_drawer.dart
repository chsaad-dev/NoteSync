import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/cloudinary_url_helper.dart';
import '../providers/auth_provider.dart';
import '../providers/biometric_provider.dart';
import '../providers/notes_provider.dart';
import '../providers/user_profile_provider.dart';
import '../screens/folders/folders_manager_screen.dart';
import '../screens/settings/settings_screen.dart';
import '../screens/trash/trash_screen.dart';
import '../screens/vault/vault_screen.dart';

class NotesDrawer extends ConsumerWidget {
  const NotesDrawer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = NoteSyncTokens.of(context);
    final authState = ref.watch(authProvider);
    final userProfileAsync = ref.watch(userProfileProvider);
    final allFolders = ref.watch(allFoldersProvider);
    final selectedFolder = ref.watch(selectedFolderProvider);

    return Drawer(
      elevation: 0,
      backgroundColor: tokens.surface,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      child: SafeArea(
        child: Column(
          children: [
            _buildProfileHeader(context, tokens, authState, userProfileAsync),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(
                  horizontal: NoteSyncSpacing.md,
                  vertical: NoteSyncSpacing.md,
                ),
                children: [
                  _DrawerRow(
                    icon: Icons.notes_rounded,
                    label: 'All Notes',
                    isSelected: selectedFolder == null,
                    onTap: () {
                      ref.read(selectedFolderProvider.notifier).state = null;
                      Navigator.pop(context);
                    },
                  ),
                  _DrawerRow(
                    icon: Icons.folder_copy_outlined,
                    label: 'Manage Folders',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const FoldersManagerScreen(),
                        ),
                      );
                    },
                  ),
                  if (allFolders.isNotEmpty) ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 16, 12, 6),
                      child: Text(
                        'FOLDERS',
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                    ),
                    ...allFolders.map(
                      (folder) => _DrawerRow(
                        icon: Icons.folder_outlined,
                        label: folder,
                        isSelected: selectedFolder == folder,
                        onTap: () {
                          ref.read(selectedFolderProvider.notifier).state = folder;
                          Navigator.pop(context);
                        },
                      ),
                    ),
                  ],
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: NoteSyncSpacing.sm),
                    child: Divider(color: tokens.border, height: 1),
                  ),
                  _DrawerRow(
                    icon: Icons.lock_outline_rounded,
                    label: 'Private Vault',
                    onTap: () async {
                      final navigator = Navigator.of(context);
                      final messenger = ScaffoldMessenger.of(context);
                      final biometricNotifier =
                          ref.read(biometricProvider.notifier);
                      final dangerColor = tokens.danger;

                      navigator.pop();
                      final success = await biometricNotifier.authenticate();
                      if (success) {
                        if (navigator.mounted) {
                          navigator.push(
                            MaterialPageRoute(
                              builder: (_) => const VaultScreen(),
                            ),
                          );
                        }
                      } else if (messenger.mounted) {
                        messenger.showSnackBar(
                          SnackBar(
                            content: const Text('Authentication failed'),
                            backgroundColor: dangerColor,
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      }
                    },
                  ),
                  _DrawerRow(
                    icon: Icons.delete_outline_rounded,
                    label: 'Trash / Deleted',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const TrashScreen(),
                        ),
                      );
                    },
                  ),
                  _DrawerRow(
                    icon: Icons.settings_outlined,
                    label: 'Settings',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const SettingsScreen(),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
            Divider(color: tokens.border, height: 1),
            Padding(
              padding: const EdgeInsets.all(NoteSyncSpacing.md),
              child: _DrawerRow(
                icon: Icons.logout_rounded,
                label: 'Sign Out',
                isDanger: true,
                onTap: () {
                  Navigator.pop(context);
                  ref.read(authProvider.notifier).signOut();
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileHeader(
    BuildContext context,
    NoteSyncTokens tokens,
    AuthState authState,
    AsyncValue userProfileAsync,
  ) {
    final fallbackEmail =
        authState is Authenticated ? (authState.user.email ?? '') : 'Offline Mode';

    final headerContent = userProfileAsync.when(
      data: (profile) {
        final displayName = profile?.displayName.isNotEmpty == true
            ? profile!.displayName
            : 'NoteSync User';
        final email = profile?.email.isNotEmpty == true
            ? profile!.email
            : fallbackEmail;
        final initialSource = displayName.isNotEmpty ? displayName : email;
        final fallbackInitial =
            initialSource.isNotEmpty ? initialSource.substring(0, 1).toUpperCase() : 'N';
        final photoUrl = profile?.photoUrl as String?;

        return Row(
          children: [
            _buildAvatar(tokens, photoUrl, fallbackInitial),
            const SizedBox(width: NoteSyncSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: tokens.inkPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    email,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: tokens.inkMuted,
                        ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
      loading: () => Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: tokens.subtleFill,
              shape: BoxShape.circle,
              border: Border.all(color: tokens.border),
            ),
            child: const Center(
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          ),
          const SizedBox(width: NoteSyncSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Loading...',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: tokens.inkPrimary,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  fallbackEmail,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: tokens.inkMuted,
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
      error: (_, __) => Row(
        children: [
          _buildInitialAvatar(tokens, 'N'),
          const SizedBox(width: NoteSyncSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'NoteSync User',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: tokens.inkPrimary,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  fallbackEmail,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: tokens.inkMuted,
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 20, 16, 18),
      decoration: BoxDecoration(
        color: tokens.surface,
        border: Border(
          bottom: BorderSide(
            color: tokens.border,
            width: NoteSyncBorders.hairlineWidth,
          ),
        ),
      ),
      child: headerContent,
    );
  }

  Widget _buildAvatar(NoteSyncTokens tokens, String? photoUrl, String fallbackInitial) {
    if (photoUrl == null || photoUrl.isEmpty) {
      return _buildInitialAvatar(tokens, fallbackInitial);
    }

    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: tokens.border,
          width: NoteSyncBorders.hairlineWidth,
        ),
      ),
      child: ClipOval(
        child: Image.network(
          optimizeCloudinaryUrl(photoUrl, width: 200),
          width: 44,
          height: 44,
          fit: BoxFit.cover,
          loadingBuilder: (context, child, loadingProgress) {
            if (loadingProgress == null) return child;
            return _buildInitialAvatar(tokens, fallbackInitial);
          },
          errorBuilder: (context, error, stackTrace) =>
              _buildInitialAvatar(tokens, fallbackInitial),
        ),
      ),
    );
  }

  Widget _buildInitialAvatar(NoteSyncTokens tokens, String initial) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: tokens.subtleFill,
        shape: BoxShape.circle,
        border: Border.all(
          color: tokens.border,
          width: NoteSyncBorders.hairlineWidth,
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        initial,
        style: TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w600,
          color: tokens.inkPrimary,
        ),
      ),
    );
  }
}

class _DrawerRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final bool isDanger;
  final VoidCallback onTap;

  const _DrawerRow({
    required this.icon,
    required this.label,
    required this.onTap,
    this.isSelected = false,
    this.isDanger = false,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = NoteSyncTokens.of(context);
    final Color foreground = isDanger
        ? tokens.danger
        : (isSelected ? tokens.accent : tokens.inkPrimary);
    final Color iconColor = isDanger
        ? tokens.danger
        : (isSelected ? tokens.accent : tokens.inkSecondary);
    final Color bgColor = isSelected
        ? tokens.accent.withValues(alpha: 0.10)
        : Colors.transparent;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Material(
        color: bgColor,
        borderRadius: BorderRadius.circular(NoteSyncRadii.input),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(NoteSyncRadii.input),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            child: Row(
              children: [
                Icon(icon, size: 20, color: iconColor),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                      color: foreground,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
