import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/di/injection_container.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/cloudinary_url_helper.dart';
import '../../../domain/entities/user_profile.dart';
import '../../../domain/usecases/delete_account.dart';
import '../../providers/auth_provider.dart';
import '../../providers/biometric_provider.dart';
import '../../providers/sync_provider.dart';
import '../../providers/theme_provider.dart';
import '../../providers/user_profile_provider.dart';
import 'active_sessions_screen.dart';
import 'backup_restore_screen.dart';
import 'edit_profile_screen.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  void _confirmDeleteAccount(BuildContext context, WidgetRef ref) {
    final tokens = NoteSyncTokens.of(context);

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        backgroundColor: tokens.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(NoteSyncRadii.card),
          side: BorderSide(
            color: tokens.border,
            width: NoteSyncBorders.hairlineWidth,
          ),
        ),
        title: Text(
          'Delete Your Account?',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: tokens.inkPrimary,
                fontWeight: FontWeight.w700,
              ),
        ),
        content: Text(
          'Warning: This action is permanent. All your notes in the cloud (Firestore), '
          'all uploaded images/videos (Cloudinary), and all local app data will be completely deleted. '
          'You will be signed out immediately.',
          style: TextStyle(color: tokens.inkSecondary),
        ),
        actions: [
          TextButton(
            style: TextButton.styleFrom(foregroundColor: tokens.inkSecondary),
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: tokens.danger),
            onPressed: () async {
              Navigator.pop(dialogContext);

              showDialog(
                context: context,
                barrierDismissible: false,
                builder: (_) => const AlertDialog(
                  content: Row(
                    children: [
                      CircularProgressIndicator(),
                      SizedBox(width: 20),
                      Text('Deleting account data...'),
                    ],
                  ),
                ),
              );

              final deleteAccountUseCase = sl<DeleteAccount>();
              final result = await deleteAccountUseCase();

              if (context.mounted) {
                Navigator.pop(context);

                result.fold(
                  (success) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Account purged successfully'),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                    Navigator.pop(context);
                  },
                  (failure) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Purging failed: ${failure.message}'),
                        backgroundColor: tokens.danger,
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                );
              }
            },
            child: const Text('Delete Everything'),
          ),
        ],
      ),
    );
  }

  Widget _buildColorDot(
    BuildContext context,
    WidgetRef ref,
    NoteSyncAccentPreset preset,
    String activeKey,
  ) {
    final tokens = NoteSyncTokens.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final swatchColor = preset.resolve(isDark: isDark);
    final checkColor = preset.resolveOnAccent(isDark: isDark);
    final isActive = preset.key == activeKey;

    return GestureDetector(
      onTap: () => ref.read(themeProvider.notifier).setPrimaryColor(preset.key),
      child: Tooltip(
        message: preset.label,
        child: Container(
          width: 40,
          height: 40,
          padding: const EdgeInsets.all(2.5),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: isActive ? tokens.inkPrimary : tokens.border,
              width: isActive ? 2.0 : NoteSyncBorders.hairlineWidth,
            ),
          ),
          child: Container(
            decoration: BoxDecoration(
              color: swatchColor,
              shape: BoxShape.circle,
            ),
            child: isActive
                ? Icon(Icons.check_rounded, color: checkColor, size: 18)
                : null,
          ),
        ),
      ),
    );
  }

  Widget _buildSectionGroup(NoteSyncTokens tokens, List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(NoteSyncRadii.card),
        border: Border.all(
          color: tokens.border,
          width: NoteSyncBorders.hairlineWidth,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }

  Widget _buildSectionLabel(BuildContext context, NoteSyncTokens tokens, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: NoteSyncSpacing.sm),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: tokens.inkMuted,
              fontSize: 11.5,
              letterSpacing: 0.9,
            ),
      ),
    );
  }

  Widget _buildAvatar(NoteSyncTokens tokens, String? photoUrl, String initial) {
    if (photoUrl == null || photoUrl.isEmpty) {
      return _buildInitialAvatar(tokens, initial);
    }

    return Container(
      width: 56,
      height: 56,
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
          width: 56,
          height: 56,
          fit: BoxFit.cover,
          loadingBuilder: (context, child, loadingProgress) {
            if (loadingProgress == null) return child;
            return _buildInitialAvatar(tokens, initial);
          },
          errorBuilder: (context, error, stackTrace) =>
              _buildInitialAvatar(tokens, initial),
        ),
      ),
    );
  }

  Widget _buildInitialAvatar(NoteSyncTokens tokens, String initial) {
    return Container(
      width: 56,
      height: 56,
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
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: tokens.inkPrimary,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = NoteSyncTokens.of(context);
    final themeState = ref.watch(themeProvider);
    final biometricState = ref.watch(biometricProvider);
    final syncState = ref.watch(syncProvider);
    final authState = ref.watch(authProvider);
    final userProfileAsync = ref.watch(userProfileProvider);

    String syncTimeText = 'Never';
    if (syncState.lastSyncTime != null) {
      final t = syncState.lastSyncTime!;
      syncTimeText =
          '${t.day}/${t.month}/${t.year} ${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
    }

    ref.listen<String?>(
      biometricProvider.select((s) => s.error),
      (previous, next) {
        if (next != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(next),
              backgroundColor: tokens.danger,
              behavior: SnackBarBehavior.floating,
            ),
          );
          ref.read(biometricProvider.notifier).clearError();
        }
      },
    );

    return Scaffold(
      backgroundColor: tokens.canvas,
      appBar: AppBar(
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        backgroundColor: tokens.canvas,
        title: const Text('Settings'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(NoteSyncSpacing.pageHorizontal),
        children: [
          userProfileAsync.when(
            data: (profile) {
              if (profile == null) return const SizedBox.shrink();
              final email = profile.email;
              final initialSource =
                  profile.displayName.isNotEmpty ? profile.displayName : email;
              final fallbackInitial = initialSource.isNotEmpty
                  ? initialSource.substring(0, 1).toUpperCase()
                  : 'N';

              return Column(
                children: [
                  _buildSectionGroup(
                    tokens,
                    [
                      Padding(
                        padding: const EdgeInsets.all(NoteSyncSpacing.lg),
                        child: Row(
                          children: [
                            _buildAvatar(tokens, profile.photoUrl, fallbackInitial),
                            const SizedBox(width: NoteSyncSpacing.lg),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    profile.displayName.isNotEmpty
                                        ? profile.displayName
                                        : 'NoteSync User',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(
                                          fontSize: 17,
                                          fontWeight: FontWeight.w600,
                                          color: tokens.inkPrimary,
                                        ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    email,
                                    style: TextStyle(
                                      color: tokens.inkMuted,
                                      fontSize: 13,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: Icon(
                                Icons.edit_outlined,
                                size: 20,
                                color: tokens.inkSecondary,
                              ),
                              tooltip: 'Edit Profile',
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        const EditProfileScreen(),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: NoteSyncSpacing.xxl),
                ],
              );
            },
            loading: () => const Padding(
              padding: EdgeInsets.only(bottom: NoteSyncSpacing.xxl),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (err, stack) => const SizedBox.shrink(),
          ),

          _buildSectionLabel(context, tokens, 'APPEARANCE & SECURITY'),
          _buildSectionGroup(
            tokens,
            [
              ListTile(
                leading: Icon(Icons.palette_outlined, color: tokens.inkSecondary),
                title: Text('Theme Mode', style: TextStyle(color: tokens.inkPrimary)),
                subtitle: Text(
                  'Select how NoteSync should look',
                  style: TextStyle(color: tokens.inkMuted, fontSize: 12.5),
                ),
                trailing: DropdownButton<ThemeMode>(
                  value: themeState.themeMode,
                  underline: const SizedBox(),
                  dropdownColor: tokens.surface,
                  style: TextStyle(color: tokens.inkPrimary, fontSize: 14),
                  onChanged: (mode) {
                    if (mode != null) {
                      ref.read(themeProvider.notifier).setThemeMode(mode);
                    }
                  },
                  items: const [
                    DropdownMenuItem(value: ThemeMode.system, child: Text('System')),
                    DropdownMenuItem(value: ThemeMode.light, child: Text('Light')),
                    DropdownMenuItem(value: ThemeMode.dark, child: Text('Dark')),
                  ],
                ),
              ),
              if (themeState.themeMode != ThemeMode.light) ...[
                Divider(color: tokens.border, height: 1),
                ListTile(
                  leading: Icon(
                    Icons.brightness_2_outlined,
                    color: tokens.inkSecondary,
                  ),
                  title: Text(
                    'OLED Pure Black',
                    style: TextStyle(color: tokens.inkPrimary),
                  ),
                  subtitle: Text(
                    'Use solid pitch black in dark theme',
                    style: TextStyle(color: tokens.inkMuted, fontSize: 12.5),
                  ),
                  trailing: Switch(
                    value: themeState.isPureBlack,
                    onChanged: (val) =>
                        ref.read(themeProvider.notifier).setPureBlack(val),
                  ),
                ),
              ],
              Divider(color: tokens.border, height: 1),
              ListTile(
                leading: Icon(
                  Icons.font_download_outlined,
                  color: tokens.inkSecondary,
                ),
                title: Text(
                  'Typography Font',
                  style: TextStyle(color: tokens.inkPrimary),
                ),
                subtitle: Text(
                  'Change the app text style',
                  style: TextStyle(color: tokens.inkMuted, fontSize: 12.5),
                ),
                trailing: DropdownButton<String>(
                  value: themeState.fontFamilyKey,
                  underline: const SizedBox(),
                  dropdownColor: tokens.surface,
                  style: TextStyle(color: tokens.inkPrimary, fontSize: 14),
                  onChanged: (fontKey) {
                    if (fontKey != null) {
                      ref.read(themeProvider.notifier).setFontFamily(fontKey);
                    }
                  },
                  items: const [
                    DropdownMenuItem(value: 'sansSerif', child: Text('Modern Sans')),
                    DropdownMenuItem(value: 'serif', child: Text('Elegant Serif')),
                    DropdownMenuItem(value: 'monospace', child: Text('Technical Mono')),
                  ],
                ),
              ),
              Divider(color: tokens.border, height: 1),
              Padding(
                padding: const EdgeInsets.all(NoteSyncSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Primary Accent Color',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        color: tokens.inkPrimary,
                      ),
                    ),
                    const SizedBox(height: NoteSyncSpacing.md),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: NoteSyncAccentPreset.values
                          .map(
                            (preset) => _buildColorDot(
                              context,
                              ref,
                              preset,
                              themeState.primaryColorKey,
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ),
              ),
              Divider(color: tokens.border, height: 1),
              ListTile(
                leading: Icon(Icons.fingerprint_rounded, color: tokens.inkSecondary),
                title: Text(
                  'Biometric Lock',
                  style: TextStyle(color: tokens.inkPrimary),
                ),
                subtitle: Text(
                  'Protect notes with fingerprint or PIN lock',
                  style: TextStyle(color: tokens.inkMuted, fontSize: 12.5),
                ),
                trailing: Switch(
                  value: biometricState.isEnabled,
                  onChanged: (val) =>
                      ref.read(biometricProvider.notifier).toggleBiometric(val),
                ),
              ),
            ],
          ),
          const SizedBox(height: NoteSyncSpacing.xxl),

          _buildSectionLabel(context, tokens, 'DATA SYNCHRONIZATION'),
          _buildSectionGroup(
            tokens,
            [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: NoteSyncSpacing.xs),
                child: Column(
                  children: [
                    ListTile(
                      leading: Icon(
                        Icons.cloud_sync_outlined,
                        color: tokens.inkSecondary,
                      ),
                      title: Text(
                        'Sync with Cloud',
                        style: TextStyle(color: tokens.inkPrimary),
                      ),
                      subtitle: Text(
                        'Last synchronized: $syncTimeText',
                        style: TextStyle(color: tokens.inkMuted, fontSize: 12.5),
                      ),
                      trailing: syncState.isSyncing
                          ? SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: tokens.accent,
                              ),
                            )
                          : ElevatedButton(
                              onPressed: () =>
                                  ref.read(syncProvider.notifier).syncNow(),
                              style: ElevatedButton.styleFrom(
                                elevation: 0,
                                shadowColor: Colors.transparent,
                                surfaceTintColor: Colors.transparent,
                                backgroundColor: tokens.accent,
                                foregroundColor: tokens.onAccent,
                              ),
                              child: const Text('Sync Now'),
                            ),
                    ),
                    if (syncState.error != null)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                        child: Row(
                          children: [
                            Icon(
                              Icons.warning_amber_rounded,
                              color: tokens.danger,
                              size: 16,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Sync Error: ${syncState.error}',
                                style: TextStyle(color: tokens.danger, fontSize: 12),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: NoteSyncSpacing.xxl),

          _buildSectionLabel(context, tokens, 'SECURITY & BACKUPS'),
          _buildSectionGroup(
            tokens,
            [
              ListTile(
                leading: Icon(Icons.devices_other_outlined, color: tokens.inkSecondary),
                title: Text(
                  'Active Sessions',
                  style: TextStyle(color: tokens.inkPrimary),
                ),
                subtitle: Text(
                  'Manage logged in devices',
                  style: TextStyle(color: tokens.inkMuted, fontSize: 12.5),
                ),
                trailing: Icon(Icons.chevron_right_rounded, color: tokens.inkMuted),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const ActiveSessionsScreen(),
                    ),
                  );
                },
              ),
              Divider(color: tokens.border, height: 1),
              ListTile(
                leading: Icon(
                  Icons.settings_backup_restore_rounded,
                  color: tokens.inkSecondary,
                ),
                title: Text(
                  'Backup & Restore',
                  style: TextStyle(color: tokens.inkPrimary),
                ),
                subtitle: Text(
                  'Export/import local notes archive',
                  style: TextStyle(color: tokens.inkMuted, fontSize: 12.5),
                ),
                trailing: Icon(Icons.chevron_right_rounded, color: tokens.inkMuted),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const BackupRestoreScreen(),
                    ),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: NoteSyncSpacing.xxl),

          _buildSectionLabel(context, tokens, 'ACCOUNT & STORAGE'),
          _buildSectionGroup(
            tokens,
            [
              ListTile(
                leading: Icon(Icons.person_outline_rounded, color: tokens.inkSecondary),
                title: Text(
                  'Edit Profile',
                  style: TextStyle(color: tokens.inkPrimary),
                ),
                subtitle: Text(
                  'Update your name and photo',
                  style: TextStyle(color: tokens.inkMuted, fontSize: 12.5),
                ),
                trailing: Icon(Icons.chevron_right_rounded, color: tokens.inkMuted),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const EditProfileScreen(),
                    ),
                  );
                },
              ),
              Divider(color: tokens.border, height: 1),
              ListTile(
                leading: Icon(Icons.email_outlined, color: tokens.inkSecondary),
                title: Text(
                  'Logged in as',
                  style: TextStyle(color: tokens.inkPrimary),
                ),
                subtitle: Text(
                  authState is Authenticated
                      ? authState.user.email ?? ''
                      : 'Offline User',
                  style: TextStyle(color: tokens.inkMuted, fontSize: 12.5),
                ),
              ),
              Divider(color: tokens.border, height: 1),
              userProfileAsync.when(
                data: (profile) {
                  if (profile == null) return const SizedBox.shrink();
                  final configLimit =
                      ref.watch(storageConfigLimitProvider).valueOrNull ??
                          kDefaultMaxStorageBytes;
                  final effectiveMaxStorage =
                      effectiveStorageLimit(profile.maxStorage, configLimit);
                  final usedMb = profile.usedStorage / (1024 * 1024);
                  final maxMb = effectiveMaxStorage / (1024 * 1024);
                  final percent = effectiveMaxStorage > 0
                      ? (profile.usedStorage / effectiveMaxStorage).clamp(0.0, 1.0)
                      : 0.0;
                  final isOverQuota = profile.usedStorage >= effectiveMaxStorage;
                  final isNearLimit = percent >= 0.9 || isOverQuota;

                  return Padding(
                    padding: const EdgeInsets.all(NoteSyncSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Cloud Storage Quota',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                                color: tokens.inkPrimary,
                              ),
                            ),
                            Text(
                              '${usedMb.toStringAsFixed(1)} MB / ${maxMb.toStringAsFixed(0)} MB',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: isNearLimit ? tokens.danger : tokens.inkSecondary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(NoteSyncRadii.sm),
                            border: Border.all(
                              color: tokens.border,
                              width: NoteSyncBorders.hairlineWidth,
                            ),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(NoteSyncRadii.sm - 1),
                            child: LinearProgressIndicator(
                              value: percent,
                              minHeight: 8,
                              backgroundColor: tokens.subtleFill,
                              color: isNearLimit ? tokens.danger : tokens.accent,
                            ),
                          ),
                        ),
                        if (isOverQuota) ...[
                          const SizedBox(height: 6),
                          Text(
                            'Warning: You have exceeded your storage limit. Image/video uploads are disabled.',
                            style: TextStyle(
                              color: tokens.danger,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                    ),
                  );
                },
                loading: () => const Padding(
                  padding: EdgeInsets.all(16.0),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (err, stack) => Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Text(
                    'Error loading storage quota: $err',
                    style: TextStyle(fontSize: 12, color: tokens.danger),
                  ),
                ),
              ),
              Divider(color: tokens.border, height: 1),
              ListTile(
                leading: Icon(Icons.delete_forever_outlined, color: tokens.danger),
                title: Text(
                  'Delete Account',
                  style: TextStyle(
                    color: tokens.danger,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  'Purge all remote data and delete account permanently',
                  style: TextStyle(color: tokens.inkMuted, fontSize: 12.5),
                ),
                onTap: () => _confirmDeleteAccount(context, ref),
              ),
            ],
          ),
          const SizedBox(height: NoteSyncSpacing.xxl),
        ],
      ),
    );
  }
}
