import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/security/session_manager.dart';
import '../../../core/theme/app_tokens.dart';
import '../../providers/auth_provider.dart';

class ActiveSessionsScreen extends ConsumerStatefulWidget {
  const ActiveSessionsScreen({super.key});

  @override
  ConsumerState<ActiveSessionsScreen> createState() =>
      _ActiveSessionsScreenState();
}

class _ActiveSessionsScreenState extends ConsumerState<ActiveSessionsScreen> {
  String? _currentDeviceId;

  @override
  void initState() {
    super.initState();
    _loadCurrentDeviceId();
  }

  Future<void> _loadCurrentDeviceId() async {
    final id = await SessionManager.getDeviceId();
    if (mounted) {
      setState(() {
        _currentDeviceId = id;
      });
    }
  }

  String _formatRelativeTime(DateTime? dateTime) {
    if (dateTime == null) return 'Unknown';
    final diff = DateTime.now().difference(dateTime);
    if (diff.isNegative) return 'Just now';
    if (diff.inDays > 0) return '${diff.inDays}d ago';
    if (diff.inHours > 0) return '${diff.inHours}h ago';
    if (diff.inMinutes > 0) return '${diff.inMinutes}m ago';
    return 'Just now';
  }

  void _revokeSession(
    BuildContext context,
    String uid,
    String deviceId,
    String deviceModel,
  ) {
    final tokens = NoteSyncTokens.of(context);

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Revoke Session?'),
        content: Text(
          'Are you sure you want to sign out and disconnect "$deviceModel" remotely?',
          style: TextStyle(color: tokens.inkSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: tokens.danger),
            onPressed: () async {
              Navigator.pop(dialogContext);

              await FirebaseFirestore.instance
                  .collection('users')
                  .doc(uid)
                  .collection('sessions')
                  .doc(deviceId)
                  .delete();

              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Session for "$deviceModel" revoked'),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              }
            },
            child: const Text('Revoke'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = NoteSyncTokens.of(context);
    final authState = ref.watch(authProvider);
    if (authState is! Authenticated) {
      return Scaffold(
        backgroundColor: tokens.canvas,
        body: Center(
          child: Text('Please log in', style: TextStyle(color: tokens.inkMuted)),
        ),
      );
    }

    final uid = authState.user.uid;

    return Scaffold(
      backgroundColor: tokens.canvas,
      appBar: AppBar(
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        backgroundColor: tokens.canvas,
        title: const Text('Active Sessions'),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('sessions')
            .orderBy('lastActiveAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Error loading sessions: ${snapshot.error}',
                style: TextStyle(color: tokens.danger),
              ),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data?.docs ?? [];
          if (docs.isEmpty) {
            return Center(
              child: Text(
                'No active sessions found',
                style: TextStyle(color: tokens.inkMuted),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(NoteSyncSpacing.pageHorizontal),
            itemCount: docs.length,
            separatorBuilder: (_, _) => const SizedBox(height: NoteSyncSpacing.md),
            itemBuilder: (context, index) {
              final data = docs[index].data();
              final deviceId = data['deviceId'] as String? ?? '';
              final deviceModel =
                  data['deviceModel'] as String? ?? 'Unknown Device';
              final osVersion = data['osVersion'] as String? ?? 'Unknown OS';

              final timestamp = data['lastActiveAt'] as Timestamp?;
              final lastActive = timestamp?.toDate();

              final isCurrent = deviceId == _currentDeviceId;

              return Material(
                color: tokens.surface,
                elevation: 0,
                surfaceTintColor: Colors.transparent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(NoteSyncRadii.card),
                  side: BorderSide(
                    color: isCurrent ? tokens.accent : tokens.border,
                    width: isCurrent ? 1.5 : NoteSyncBorders.hairlineWidth,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: NoteSyncSpacing.lg,
                    vertical: NoteSyncSpacing.md,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        isCurrent
                            ? Icons.phone_android_rounded
                            : Icons.devices_other_rounded,
                        size: 28,
                        color: isCurrent ? tokens.accent : tokens.inkSecondary,
                      ),
                      const SizedBox(width: NoteSyncSpacing.lg),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    deviceModel,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 15.5,
                                      color: tokens.inkPrimary,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                if (isCurrent) ...[
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: tokens.accent.withValues(alpha: 0.12),
                                      borderRadius:
                                          BorderRadius.circular(NoteSyncRadii.pill),
                                    ),
                                    child: Text(
                                      'This device',
                                      style: TextStyle(
                                        color: tokens.accent,
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(
                              osVersion,
                              style: TextStyle(
                                fontSize: 13,
                                color: tokens.inkSecondary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Active: ${_formatRelativeTime(lastActive)}',
                              style: TextStyle(
                                fontSize: 12,
                                color: tokens.inkMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (!isCurrent)
                        IconButton(
                          icon: Icon(
                            Icons.exit_to_app_rounded,
                            color: tokens.danger,
                          ),
                          tooltip: 'Revoke session',
                          onPressed: () => _revokeSession(
                            context,
                            uid,
                            deviceId,
                            deviceModel,
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
