import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:notesync/core/di/injection_container.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../domain/entities/note_entity.dart';
import '../../../domain/repository/note_repository.dart';
import '../../providers/notes_provider.dart';
import '../../providers/sync_provider.dart';
import '../../widgets/filter_pill_bar.dart';
import '../../widgets/note_card.dart';
import '../../widgets/notes_drawer.dart';
import '../note_editor/note_editor_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _searchController.text = ref.read(searchQueryProvider);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = NoteSyncTokens.of(context);
    final filteredNotes = ref.watch(filteredNotesProvider);
    final allTags = ref.watch(allTagsProvider);
    final selectedTag = ref.watch(selectedTagProvider);
    final selectedFolder = ref.watch(selectedFolderProvider);
    final searchQuery = ref.watch(searchQueryProvider);
    final syncState = ref.watch(syncProvider);

    final pinnedNotes = filteredNotes.where((note) => note.isPinned).toList();
    final unpinnedNotes = filteredNotes.where((note) => !note.isPinned).toList();
    final hasFilterBar =
        allTags.isNotEmpty || (selectedFolder != null && selectedFolder.isNotEmpty);

    return Scaffold(
      appBar: AppBar(
        title: const Text('NoteSync'),
        actions: [
          _buildSyncIndicator(context, tokens, syncState),
          const SizedBox(width: 8),
        ],
      ),
      drawer: const NotesDrawer(),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                NoteSyncSpacing.pageHorizontal,
                NoteSyncSpacing.sm,
                NoteSyncSpacing.pageHorizontal,
                NoteSyncSpacing.md,
              ),
              child: TextField(
                controller: _searchController,
                onChanged: (val) =>
                    ref.read(searchQueryProvider.notifier).state = val,
                decoration: InputDecoration(
                  hintText: 'Search notes, tags...',
                  fillColor: tokens.surface,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    size: 20,
                    color: tokens.inkMuted,
                  ),
                  suffixIcon: searchQuery.isNotEmpty
                      ? IconButton(
                          icon: Icon(
                            Icons.close_rounded,
                            size: 18,
                            color: tokens.inkMuted,
                          ),
                          onPressed: () {
                            _searchController.clear();
                            ref.read(searchQueryProvider.notifier).state = '';
                          },
                        )
                      : null,
                ),
              ),
            ),
            if (hasFilterBar) ...[
              FilterPillBar(
                tags: allTags,
                selectedTag: selectedTag,
                onSelectTag: (tag) =>
                    ref.read(selectedTagProvider.notifier).state = tag,
                selectedFolder: selectedFolder,
                onClearFolder: () =>
                    ref.read(selectedFolderProvider.notifier).state = null,
              ),
              const SizedBox(height: NoteSyncSpacing.md),
            ],
            Expanded(
              child: filteredNotes.isEmpty
                  ? _buildEmptyState(context, tokens, selectedTag, selectedFolder)
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(
                        NoteSyncSpacing.pageHorizontal,
                        NoteSyncSpacing.xs,
                        NoteSyncSpacing.pageHorizontal,
                        88,
                      ),
                      children: [
                        if (pinnedNotes.isNotEmpty) ...[
                          _buildSectionLabel(context, 'PINNED'),
                          const SizedBox(height: NoteSyncSpacing.sm),
                          _buildNotesGrid(context, pinnedNotes),
                          const SizedBox(height: NoteSyncSpacing.xxl),
                        ],
                        if (unpinnedNotes.isNotEmpty) ...[
                          if (pinnedNotes.isNotEmpty) ...[
                            _buildSectionLabel(context, 'RECENT'),
                            const SizedBox(height: NoteSyncSpacing.sm),
                          ],
                          _buildNotesGrid(context, unpinnedNotes),
                        ],
                      ],
                    ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        elevation: 0,
        focusElevation: 0,
        hoverElevation: 0,
        highlightElevation: 0,
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const NoteEditorScreen()),
          );
        },
        backgroundColor: tokens.accent,
        foregroundColor: tokens.onAccent,
        child: const Icon(Icons.add_rounded),
      ),
    );
  }

  Widget _buildSectionLabel(BuildContext context, String label) {
    return Text(
      label,
      style: Theme.of(context).textTheme.labelSmall,
    );
  }

  Widget _buildSyncIndicator(
    BuildContext context,
    NoteSyncTokens tokens,
    SyncState state,
  ) {
    if (state.isSyncing) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: SizedBox(
          height: 18,
          width: 18,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: tokens.accent,
          ),
        ),
      );
    }

    if (state.error != null) {
      return IconButton(
        icon: Icon(Icons.sync_problem_outlined, color: tokens.danger, size: 22),
        tooltip: 'Sync error: ${state.error}. Tap to retry.',
        onPressed: () => ref.read(syncProvider.notifier).syncNow(),
      );
    }

    return IconButton(
      icon: Icon(Icons.cloud_done_outlined, color: tokens.inkMuted, size: 22),
      tooltip:
          'All notes synced. Last sync: ${state.lastSyncTime != null ? _formatTime(state.lastSyncTime!) : "Never"}',
      onPressed: () => ref.read(syncProvider.notifier).syncNow(),
    );
  }

  Widget _buildEmptyState(
    BuildContext context,
    NoteSyncTokens tokens,
    String? tag,
    String? folder,
  ) {
    final message = tag != null
        ? 'No notes matching #$tag'
        : folder != null
            ? 'No notes in "$folder"'
            : 'No notes yet';

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(NoteSyncSpacing.xxl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.notes_outlined,
              size: 48,
              color: tokens.inkMuted.withValues(alpha: 0.6),
            ),
            const SizedBox(height: NoteSyncSpacing.md),
            Text(
              message,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: tokens.inkSecondary,
                  ),
            ),
            const SizedBox(height: NoteSyncSpacing.xs),
            Text(
              'Tap + to create a note',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: tokens.inkMuted,
                  ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNotesGrid(BuildContext context, List<NoteEntity> notes) {
    final width = MediaQuery.of(context).size.width;
    final columnCount = width > 600 ? 3 : 2;
    final columns = List<List<NoteEntity>>.generate(columnCount, (_) => []);

    for (var i = 0; i < notes.length; i++) {
      columns[i % columnCount].add(notes[i]);
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var col = 0; col < columnCount; col++) ...[
          if (col > 0) const SizedBox(width: NoteSyncSpacing.md),
          Expanded(
            child: Column(
              children: [
                for (var row = 0; row < columns[col].length; row++) ...[
                  if (row > 0) const SizedBox(height: NoteSyncSpacing.md),
                  NoteCard(
                    note: columns[col][row],
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              NoteEditorScreen(note: columns[col][row]),
                        ),
                      );
                    },
                    onLongPress: () =>
                        _showNoteContextMenu(context, columns[col][row]),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }

  void _showNoteContextMenu(BuildContext context, NoteEntity note) {
    final tokens = NoteSyncTokens.of(context);

    showModalBottomSheet(
      context: context,
      backgroundColor: tokens.surface,
      elevation: 0,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(top: 10, bottom: 6),
                decoration: BoxDecoration(
                  color: tokens.border,
                  borderRadius: BorderRadius.circular(NoteSyncRadii.pill),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: NoteSyncSpacing.xl,
                vertical: NoteSyncSpacing.md,
              ),
              child: Text(
                note.title.isEmpty ? 'Untitled' : note.title,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: tokens.inkPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Divider(color: tokens.border, height: 1),
            ListTile(
              leading: Icon(
                note.isPinned
                    ? Icons.push_pin_rounded
                    : Icons.push_pin_outlined,
                color: note.isPinned ? tokens.accent : tokens.inkSecondary,
              ),
              title: Text(
                note.isPinned ? 'Unpin Note' : 'Pin Note',
                style: TextStyle(color: tokens.inkPrimary),
              ),
              onTap: () async {
                Navigator.pop(sheetContext);
                final repo = sl<NoteRepository>();
                final updatedNote = note.copyWith(
                  isPinned: !note.isPinned,
                  updatedAt: DateTime.now(),
                  isSynced: false,
                );
                await repo.saveNote(updatedNote);
              },
            ),
            Divider(color: tokens.border, height: 1),
            ListTile(
              leading: Icon(Icons.delete_outline_rounded, color: tokens.danger),
              title: Text(
                'Move to Trash',
                style: TextStyle(color: tokens.danger),
              ),
              onTap: () async {
                Navigator.pop(sheetContext);
                final repo = sl<NoteRepository>();
                final result = await repo.deleteNote(note.noteId);
                if (!context.mounted) return;
                result.fold(
                  (_) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Note moved to trash'),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                  (failure) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Failed: ${failure.message}'),
                        backgroundColor: tokens.danger,
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                );
              },
            ),
            const SizedBox(height: NoteSyncSpacing.sm),
          ],
        ),
      ),
    );
  }

  String _formatTime(DateTime time) {
    return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }
}
