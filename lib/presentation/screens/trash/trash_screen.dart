import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/di/injection_container.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/quill_helper.dart';
import '../../../domain/entities/note_entity.dart';
import '../../../domain/repository/note_repository.dart';
import '../../providers/notes_provider.dart';

class TrashScreen extends ConsumerWidget {
  const TrashScreen({super.key});

  void _restoreNote(BuildContext context, WidgetRef ref, NoteEntity note) async {
    final tokens = NoteSyncTokens.of(context);
    final restoredNote = note.copyWith(
      isDeleted: false,
      isSynced: false,
      updatedAt: DateTime.now(),
    );
    final repo = sl<NoteRepository>();
    final result = await repo.saveNote(restoredNote);

    if (!context.mounted) return;
    result.fold(
      (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Note restored'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      },
      (failure) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to restore: ${failure.message}'),
            backgroundColor: tokens.danger,
            behavior: SnackBarBehavior.floating,
          ),
        );
      },
    );
  }

  void _confirmPermanentDelete(
    BuildContext context,
    WidgetRef ref,
    NoteEntity note,
  ) {
    final tokens = NoteSyncTokens.of(context);

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Permanently?'),
        content: Text(
          'This action cannot be undone. All text contents and attached Cloudinary media will be permanently deleted.',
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

              final repo = sl<NoteRepository>();
              final result =
                  await repo.deleteNote(note.noteId, permanent: true);

              if (!context.mounted) return;
              result.fold(
                (success) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Note permanently deleted'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
                (failure) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Delete failed: ${failure.message}'),
                      backgroundColor: tokens.danger,
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
              );
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = NoteSyncTokens.of(context);
    final trashNotesAsync = ref.watch(trashStreamProvider);

    return Scaffold(
      backgroundColor: tokens.canvas,
      appBar: AppBar(
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        backgroundColor: tokens.canvas,
        title: const Text('Trash'),
      ),
      body: SafeArea(
        child: trashNotesAsync.when(
          data: (notes) {
            if (notes.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(NoteSyncSpacing.xxl),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.delete_outline_rounded,
                        size: 48,
                        color: tokens.inkMuted.withValues(alpha: 0.6),
                      ),
                      const SizedBox(height: NoteSyncSpacing.md),
                      Text(
                        'Trash is empty',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              color: tokens.inkSecondary,
                            ),
                      ),
                      const SizedBox(height: NoteSyncSpacing.xs),
                      Text(
                        'Deleted notes appear here until permanently removed',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: tokens.inkMuted,
                            ),
                      ),
                    ],
                  ),
                ),
              );
            }

            final width = MediaQuery.of(context).size.width;
            final columnCount = width > 600 ? 3 : 2;
            final columns =
                List<List<NoteEntity>>.generate(columnCount, (_) => []);
            for (var i = 0; i < notes.length; i++) {
              columns[i % columnCount].add(notes[i]);
            }

            return ListView(
              padding: const EdgeInsets.all(NoteSyncSpacing.pageHorizontal),
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var col = 0; col < columnCount; col++) ...[
                      if (col > 0) const SizedBox(width: NoteSyncSpacing.md),
                      Expanded(
                        child: Column(
                          children: [
                            for (var row = 0;
                                row < columns[col].length;
                                row++) ...[
                              if (row > 0)
                                const SizedBox(height: NoteSyncSpacing.md),
                              _buildTrashCard(
                                context,
                                ref,
                                tokens,
                                columns[col][row],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, stack) => Center(
            child: Text(
              'Error loading trash: $err',
              style: TextStyle(color: tokens.danger),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTrashCard(
    BuildContext context,
    WidgetRef ref,
    NoteSyncTokens tokens,
    NoteEntity note,
  ) {
    final plainBody = QuillHelper.toPlainText(note.body);
    final hasTitle = note.title.trim().isNotEmpty;

    return Material(
      color: tokens.surface,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(NoteSyncRadii.card),
        side: BorderSide(
          color: tokens.border,
          width: NoteSyncBorders.hairlineWidth,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              hasTitle ? note.title : 'Untitled',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: hasTitle ? tokens.inkPrimary : tokens.inkMuted,
                    fontWeight: FontWeight.w600,
                  ),
            ),
            if (plainBody.isNotEmpty) ...[
              const SizedBox(height: NoteSyncSpacing.sm),
              Text(
                plainBody,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: tokens.inkSecondary,
                      fontSize: 13.5,
                      height: 1.45,
                    ),
              ),
            ],
            const SizedBox(height: NoteSyncSpacing.md),
            Divider(color: tokens.border, height: 1),
            const SizedBox(height: NoteSyncSpacing.xs),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                IconButton(
                  visualDensity: VisualDensity.compact,
                  icon: Icon(
                    Icons.restore_rounded,
                    size: 20,
                    color: tokens.accent,
                  ),
                  tooltip: 'Restore Note',
                  onPressed: () => _restoreNote(context, ref, note),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  icon: Icon(
                    Icons.delete_forever_outlined,
                    size: 20,
                    color: tokens.danger,
                  ),
                  tooltip: 'Delete Permanently',
                  onPressed: () => _confirmPermanentDelete(context, ref, note),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
