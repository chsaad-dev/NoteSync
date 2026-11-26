import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/quill_helper.dart';
import '../../../domain/entities/note_entity.dart';
import '../../providers/notes_provider.dart';
import '../note_editor/note_editor_screen.dart';

class VaultScreen extends ConsumerWidget {
  const VaultScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = NoteSyncTokens.of(context);
    final vaultNotesAsync = ref.watch(vaultStreamProvider);

    return Scaffold(
      backgroundColor: tokens.canvas,
      appBar: AppBar(
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        backgroundColor: tokens.canvas,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.lock_outline_rounded, size: 19, color: tokens.accent),
            const SizedBox(width: 8),
            const Text('Private Vault'),
          ],
        ),
      ),
      body: SafeArea(
        child: vaultNotesAsync.when(
          data: (notes) {
            if (notes.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(NoteSyncSpacing.xxl),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.lock_outline_rounded,
                        size: 48,
                        color: tokens.inkMuted.withValues(alpha: 0.6),
                      ),
                      const SizedBox(height: NoteSyncSpacing.md),
                      Text(
                        'Your Private Vault is Empty',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              color: tokens.inkSecondary,
                            ),
                      ),
                      const SizedBox(height: NoteSyncSpacing.xs),
                      Text(
                        'Lock sensitive notes from the editor menu to secure them here.',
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
                              _buildVaultNoteCard(
                                context,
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
          error: (e, _) => Center(
            child: Text(
              'Error loading vault: $e',
              style: TextStyle(color: tokens.danger),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildVaultNoteCard(
    BuildContext context,
    NoteSyncTokens tokens,
    NoteEntity note,
  ) {
    final plainBody = QuillHelper.toPlainText(note.body);
    final hasTitle = note.title.trim().isNotEmpty;
    final hasFolder = note.folderId != null && note.folderId!.trim().isNotEmpty;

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
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => NoteEditorScreen(note: note),
            ),
          );
        },
        borderRadius: BorderRadius.circular(NoteSyncRadii.card),
        child: Padding(
          padding: const EdgeInsets.all(14.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      hasTitle ? note.title : 'Untitled',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: hasTitle ? tokens.inkPrimary : tokens.inkMuted,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Padding(
                    padding: const EdgeInsets.only(top: 2.0),
                    child: Icon(
                      Icons.lock_outline_rounded,
                      size: 14,
                      color: tokens.accent,
                    ),
                  ),
                ],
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
              if (hasFolder) ...[
                const SizedBox(height: NoteSyncSpacing.md),
                Row(
                  children: [
                    Icon(
                      Icons.folder_outlined,
                      size: 12,
                      color: tokens.inkMuted,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        note.folderId!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: tokens.inkMuted,
                              fontSize: 11.5,
                            ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
