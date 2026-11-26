import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/di/injection_container.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../domain/usecases/delete_folder.dart';
import '../../../domain/usecases/rename_folder.dart';
import '../../providers/notes_provider.dart';

class FoldersManagerScreen extends ConsumerWidget {
  const FoldersManagerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = NoteSyncTokens.of(context);
    final allFolders = ref.watch(allFoldersProvider);
    final notesAsync = ref.watch(notesStreamProvider);

    return Scaffold(
      backgroundColor: tokens.canvas,
      appBar: AppBar(
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        backgroundColor: tokens.canvas,
        title: const Text('Manage Folders'),
      ),
      body: notesAsync.when(
        data: (notes) {
          if (allFolders.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(NoteSyncSpacing.xxl),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.folder_open_outlined,
                      size: 48,
                      color: tokens.inkMuted.withValues(alpha: 0.6),
                    ),
                    const SizedBox(height: NoteSyncSpacing.md),
                    Text(
                      'No folders yet',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: tokens.inkSecondary,
                          ),
                    ),
                    const SizedBox(height: NoteSyncSpacing.xs),
                    Text(
                      'Folders appear here when you assign one to a note',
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

          final folderCounts = <String, int>{};
          for (final folder in allFolders) {
            folderCounts[folder] =
                notes.where((n) => n.folderId == folder).length;
          }

          return ListView.separated(
            padding: const EdgeInsets.all(NoteSyncSpacing.pageHorizontal),
            itemCount: allFolders.length,
            separatorBuilder: (_, _) => const SizedBox(height: NoteSyncSpacing.md),
            itemBuilder: (context, index) {
              final folder = allFolders[index];
              final count = folderCounts[folder] ?? 0;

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
                  padding: const EdgeInsets.symmetric(
                    horizontal: NoteSyncSpacing.lg,
                    vertical: NoteSyncSpacing.md,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: tokens.subtleFill,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: tokens.border,
                            width: NoteSyncBorders.hairlineWidth,
                          ),
                        ),
                        child: Icon(
                          Icons.folder_outlined,
                          size: 20,
                          color: tokens.inkSecondary,
                        ),
                      ),
                      const SizedBox(width: NoteSyncSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              folder,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(
                                    color: tokens.inkPrimary,
                                    fontWeight: FontWeight.w600,
                                  ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '$count ${count == 1 ? "note" : "notes"}',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(color: tokens.inkMuted),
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
                        onPressed: () =>
                            _renameFolderDialog(context, ref, folder),
                        tooltip: 'Rename Folder',
                      ),
                      IconButton(
                        icon: Icon(
                          Icons.delete_outline_rounded,
                          size: 20,
                          color: tokens.danger,
                        ),
                        onPressed: () =>
                            _deleteFolderDialog(context, ref, folder, count),
                        tooltip: 'Delete Folder',
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Text(
            'Error loading folders: $e',
            style: TextStyle(color: tokens.danger),
          ),
        ),
      ),
    );
  }

  void _renameFolderDialog(
    BuildContext context,
    WidgetRef ref,
    String currentName,
  ) {
    final tokens = NoteSyncTokens.of(context);
    final controller = TextEditingController(text: currentName);

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Rename Folder'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            hintText: 'New folder name',
            labelText: 'Folder Name',
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              final newName = controller.text.trim();
              if (newName.isEmpty || newName == currentName) {
                Navigator.pop(dialogContext);
                return;
              }

              Navigator.pop(dialogContext);
              final renameFolderUseCase = sl<RenameFolder>();
              final result = await renameFolderUseCase(currentName, newName);

              if (context.mounted) {
                result.fold(
                  (_) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Folder renamed to "$newName"'),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                  (failure) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Rename failed: ${failure.message}'),
                        backgroundColor: tokens.danger,
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                );
              }
            },
            child: const Text('Rename'),
          ),
        ],
      ),
    );
  }

  void _deleteFolderDialog(
    BuildContext context,
    WidgetRef ref,
    String folderName,
    int count,
  ) {
    final tokens = NoteSyncTokens.of(context);

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Delete Folder "$folderName"?'),
        content: Text(
          'This folder contains $count ${count == 1 ? "note" : "notes"}.\n\n'
          'What would you like to do with the notes?',
          style: TextStyle(color: tokens.inkSecondary),
        ),
        actionsAlignment: MainAxisAlignment.spaceBetween,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              TextButton(
                onPressed: () async {
                  Navigator.pop(dialogContext);
                  final deleteFolderUseCase = sl<DeleteFolder>();
                  final result =
                      await deleteFolderUseCase(folderName, deleteNotes: false);

                  if (context.mounted) {
                    result.fold(
                      (_) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Folder deleted. Notes moved to uncategorized.',
                            ),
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
                  }
                },
                child: Text(
                  'Keep Notes (Uncategorize)',
                  style: TextStyle(color: tokens.inkPrimary),
                ),
              ),
              TextButton(
                onPressed: () async {
                  Navigator.pop(dialogContext);
                  final deleteFolderUseCase = sl<DeleteFolder>();
                  final result =
                      await deleteFolderUseCase(folderName, deleteNotes: true);

                  if (context.mounted) {
                    result.fold(
                      (_) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Folder and notes moved to Trash'),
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
                  }
                },
                child: Text(
                  'Delete Folder & Notes',
                  style: TextStyle(color: tokens.danger),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
