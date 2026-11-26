import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_tokens.dart';
import '../../providers/biometric_provider.dart';

class AppLockScreen extends ConsumerWidget {
  const AppLockScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = NoteSyncTokens.of(context);
    final biometricState = ref.watch(biometricProvider);

    return Scaffold(
      backgroundColor: tokens.canvas,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: NoteSyncSpacing.xl,
              vertical: NoteSyncSpacing.xxl,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    color: tokens.surface,
                    borderRadius: BorderRadius.circular(NoteSyncRadii.lg),
                    border: Border.all(
                      color: tokens.border,
                      width: NoteSyncBorders.hairlineWidth,
                    ),
                  ),
                  child: Icon(
                    Icons.lock_outline_rounded,
                    size: 32,
                    color: tokens.accent,
                  ),
                ),
                const SizedBox(height: NoteSyncSpacing.lg),
                Text(
                  'NoteSync is Locked',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        color: tokens.inkPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: NoteSyncSpacing.xs),
                Text(
                  'Authentication is required to access your notes.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: tokens.inkMuted,
                      ),
                ),
                const SizedBox(height: 32),
                ElevatedButton.icon(
                  onPressed: () =>
                      ref.read(biometricProvider.notifier).authenticate(),
                  icon: const Icon(Icons.fingerprint_rounded),
                  label: const Text('Unlock NoteSync'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: tokens.accent,
                    foregroundColor: tokens.onAccent,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 15,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(NoteSyncRadii.input),
                    ),
                    elevation: 0,
                    shadowColor: Colors.transparent,
                    surfaceTintColor: Colors.transparent,
                  ),
                ),
                if (biometricState.error != null) ...[
                  const SizedBox(height: NoteSyncSpacing.lg),
                  Text(
                    biometricState.error!,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: tokens.danger, fontSize: 12.5),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
