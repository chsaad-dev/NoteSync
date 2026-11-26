import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/di/injection_container.dart';
import '../../../core/services/backup_service.dart';
import '../../../core/theme/app_tokens.dart';

class BackupRestoreScreen extends ConsumerStatefulWidget {
  const BackupRestoreScreen({super.key});

  @override
  ConsumerState<BackupRestoreScreen> createState() =>
      _BackupRestoreScreenState();
}

class _BackupRestoreScreenState extends ConsumerState<BackupRestoreScreen> {
  bool _isLoading = false;

  void _showLoading(bool show) {
    setState(() {
      _isLoading = show;
    });
  }

  void _triggerExport() {
    final tokens = NoteSyncTokens.of(context);
    final passwordController = TextEditingController();
    final confirmController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Export Backup'),
        content: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Enter a secure password to encrypt your backup ZIP. '
                  'You will need this exact password to restore your notes later.',
                  style: TextStyle(fontSize: 13, color: tokens.inkSecondary),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: passwordController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Password',
                  ),
                  validator: (val) {
                    if (val == null || val.length < 6) {
                      return 'Password must be at least 6 characters';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: confirmController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Confirm Password',
                  ),
                  validator: (val) {
                    if (val != passwordController.text) {
                      return 'Passwords do not match';
                    }
                    return null;
                  },
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              if (formKey.currentState?.validate() ?? false) {
                Navigator.pop(dialogContext);
                _showLoading(true);
                await Future.delayed(const Duration(milliseconds: 100));

                try {
                  final backupService = sl<BackupService>();
                  await backupService.exportBackup(passwordController.text);

                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Backup ZIP exported successfully'),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  }
                } catch (e) {
                  if (mounted) {
                    showDialog(
                      context: context,
                      builder: (errContext) => AlertDialog(
                        title: Text(
                          'Export Failed',
                          style: TextStyle(color: tokens.danger),
                        ),
                        content: Text(e.toString().replaceAll('Exception: ', '')),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(errContext),
                            child: const Text('OK'),
                          ),
                        ],
                      ),
                    );
                  }
                } finally {
                  _showLoading(false);
                }
              }
            },
            child: const Text('Export'),
          ),
        ],
      ),
    );
  }

  void _triggerImport() async {
    final tokens = NoteSyncTokens.of(context);
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['zip'],
      );

      if (result == null || result.files.single.path == null) {
        return;
      }

      final filePath = result.files.single.path!;
      final passwordController = TextEditingController();
      final formKey = GlobalKey<FormState>();

      if (!mounted) return;

      showDialog(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Import Backup'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Enter the password used to encrypt this backup file to decrypt and restore your notes.',
                    style: TextStyle(fontSize: 13, color: tokens.inkSecondary),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: passwordController,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Backup Password',
                    ),
                    validator: (val) {
                      if (val == null || val.isEmpty) {
                        return 'Password is required';
                      }
                      return null;
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () async {
                if (formKey.currentState?.validate() ?? false) {
                  Navigator.pop(dialogContext);
                  _showLoading(true);
                  await Future.delayed(const Duration(milliseconds: 100));

                  try {
                    final backupService = sl<BackupService>();
                    final summary = await backupService.importBackup(
                      filePath,
                      passwordController.text,
                    );

                    if (mounted) {
                      showDialog(
                        context: context,
                        builder: (okContext) => AlertDialog(
                          title: Text(
                            'Import Successful',
                            style: TextStyle(color: tokens.success),
                          ),
                          content: Text(
                            'Notes imported: ${summary.imported}\n'
                            'Skipped conflicts: ${summary.skipped}',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(okContext),
                              child: const Text('OK'),
                            ),
                          ],
                        ),
                      );
                    }
                  } catch (e) {
                    if (mounted) {
                      showDialog(
                        context: context,
                        builder: (errContext) => AlertDialog(
                          title: Text(
                            'Import Failed',
                            style: TextStyle(color: tokens.danger),
                          ),
                          content: Text(
                            e.toString().replaceAll('Exception: ', ''),
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(errContext),
                              child: const Text('OK'),
                            ),
                          ],
                        ),
                      );
                    }
                  } finally {
                    _showLoading(false);
                  }
                }
              },
              child: const Text('Import'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('File picker failed: $e'),
            backgroundColor: tokens.danger,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = NoteSyncTokens.of(context);

    return Scaffold(
      backgroundColor: tokens.canvas,
      appBar: AppBar(
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        backgroundColor: tokens.canvas,
        title: const Text('Backup & Restore'),
      ),
      body: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.all(NoteSyncSpacing.pageHorizontal),
            children: [
              Container(
                padding: const EdgeInsets.all(NoteSyncSpacing.lg),
                decoration: BoxDecoration(
                  color: tokens.warning.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(NoteSyncRadii.card),
                  border: Border.all(
                    color: tokens.warning.withValues(alpha: 0.4),
                    width: NoteSyncBorders.hairlineWidth,
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      color: tokens.warning,
                      size: 24,
                    ),
                    const SizedBox(width: NoteSyncSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'CRITICAL WARNING',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: tokens.warning,
                              fontSize: 12,
                              letterSpacing: 0.6,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Backup encryption is password-protected. This password cannot be recovered by NoteSync. '
                            'If you forget this password, your backup file will be permanently unreadable.',
                            style: TextStyle(
                              color: tokens.inkSecondary,
                              fontSize: 13,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: NoteSyncSpacing.xxl),
              _buildActionCard(
                tokens: tokens,
                icon: Icons.upload_file_outlined,
                title: 'Export Database Backup',
                description:
                    'Generate a password-encrypted ZIP archive containing all your notes and folders. '
                    'You can share this file or save it securely on your device.',
                action: SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      elevation: 0,
                      shadowColor: Colors.transparent,
                      surfaceTintColor: Colors.transparent,
                      backgroundColor: tokens.accent,
                      foregroundColor: tokens.onAccent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(NoteSyncRadii.input),
                      ),
                    ),
                    onPressed: _triggerExport,
                    child: const Text(
                      'Export ZIP Backup',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: NoteSyncSpacing.lg),
              _buildActionCard(
                tokens: tokens,
                icon: Icons.download_for_offline_outlined,
                title: 'Restore Database Backup',
                description:
                    'Restore notes and folders from a previously exported password-encrypted NoteSync backup ZIP. '
                    'Duplicate notes will be skipped automatically.',
                action: SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      backgroundColor: tokens.surface,
                      foregroundColor: tokens.inkPrimary,
                      elevation: 0,
                      side: BorderSide(
                        color: tokens.border,
                        width: NoteSyncBorders.hairlineWidth,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(NoteSyncRadii.input),
                      ),
                    ),
                    onPressed: _triggerImport,
                    child: const Text(
                      'Import ZIP Backup',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (_isLoading)
            const Stack(
              children: [
                ModalBarrier(
                  dismissible: false,
                  color: Colors.black38,
                ),
                Center(
                  child: CircularProgressIndicator(),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildActionCard({
    required NoteSyncTokens tokens,
    required IconData icon,
    required String title,
    required String description,
    required Widget action,
  }) {
    return Container(
      padding: const EdgeInsets.all(NoteSyncSpacing.lg),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(NoteSyncRadii.card),
        border: Border.all(
          color: tokens.border,
          width: NoteSyncBorders.hairlineWidth,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: tokens.accent, size: 24),
              const SizedBox(width: NoteSyncSpacing.md),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 16,
                    color: tokens.inkPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: NoteSyncSpacing.sm),
          Text(
            description,
            style: TextStyle(
              color: tokens.inkMuted,
              fontSize: 13,
              height: 1.4,
            ),
          ),
          const SizedBox(height: NoteSyncSpacing.lg),
          action,
        ],
      ),
    );
  }
}
