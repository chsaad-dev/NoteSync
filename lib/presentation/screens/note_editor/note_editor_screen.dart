import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:image_picker/image_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:video_player/video_player.dart';

import '../../../core/di/injection_container.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/cloudinary_url_helper.dart';
import '../../../core/utils/quill_helper.dart';
import '../../../domain/entities/note_entity.dart';
import '../../../domain/entities/user_profile.dart';
import '../../../domain/repository/note_repository.dart';
import '../../providers/biometric_provider.dart';
import '../../providers/editor_provider.dart';
import '../../providers/media_limits_provider.dart';
import '../../providers/notes_provider.dart';
import '../../providers/user_profile_provider.dart';

const bool kVideosEnabled = false;

class NoteEditorScreen extends ConsumerStatefulWidget {
  final NoteEntity? note;

  const NoteEditorScreen({super.key, this.note});

  @override
  ConsumerState<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends ConsumerState<NoteEditorScreen> {
  final _titleController = TextEditingController();
  final _editorFocusNode = FocusNode();
  QuillController? _quillController;
  final ImagePicker _imagePicker = ImagePicker();
  bool _initialized = false;
  AutocompleteTrigger? _activeTrigger;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(noteEditorProvider.notifier).initNote(widget.note);
      final editorState = ref.read(noteEditorProvider);
      final note = editorState.note;

      if (note != null) {
        _titleController.text = note.title;

        final bodyText = note.body;
        if (bodyText.startsWith('[')) {
          try {
            final deltaJson = jsonDecode(bodyText) as List<dynamic>;
            _quillController = QuillController(
              document: Document.fromJson(deltaJson),
              selection: const TextSelection.collapsed(offset: 0),
            );
          } catch (_) {
            _quillController = QuillController.basic();
          }
        } else {
          _quillController = QuillController(
            document: Document()..insert(0, bodyText),
            selection: const TextSelection.collapsed(offset: 0),
          );
        }

        _quillController!.document.changes.listen((_) {
          final contentJson =
              jsonEncode(_quillController!.document.toDelta().toJson());
          ref.read(noteEditorProvider.notifier).updateNoteContent(body: contentJson);
        });

        _quillController!.addListener(_onEditorStateChanged);

        setState(() {
          _initialized = true;
        });
      }
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _editorFocusNode.dispose();
    _quillController?.removeListener(_onEditorStateChanged);
    _quillController?.dispose();
    super.dispose();
  }

  void _addTag(String tag) {
    if (tag.trim().isEmpty) return;
    final editorState = ref.read(noteEditorProvider);
    final note = editorState.note;
    if (note == null) return;

    final cleanedTag = tag.trim().toLowerCase();
    if (!note.tags.contains(cleanedTag)) {
      final updatedTags = List<String>.from(note.tags)..add(cleanedTag);
      ref.read(noteEditorProvider.notifier).updateNoteContent(tags: updatedTags);
    }
  }

  void _removeTag(String tag) {
    final editorState = ref.read(noteEditorProvider);
    final note = editorState.note;
    if (note == null) return;

    final updatedTags = List<String>.from(note.tags)..remove(tag);
    ref.read(noteEditorProvider.notifier).updateNoteContent(tags: updatedTags);
  }

  void _showFolderDialog(BuildContext context, NoteEntity note) {
    final tokens = NoteSyncTokens.of(context);
    final controller = TextEditingController(text: note.folderId ?? '');

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Folder'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            hintText: 'e.g. Work, Personal',
          ),
          onSubmitted: (val) {
            Navigator.pop(dialogContext);
            ref
                .read(noteEditorProvider.notifier)
                .updateNoteContent(folderId: val.trim());
          },
        ),
        actions: [
          if (note.folderId != null && note.folderId!.trim().isNotEmpty)
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                ref
                    .read(noteEditorProvider.notifier)
                    .updateNoteContent(folderId: '');
              },
              child: Text('Clear', style: TextStyle(color: tokens.danger)),
            ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(
              'Cancel',
              style: TextStyle(color: tokens.inkSecondary),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              ref
                  .read(noteEditorProvider.notifier)
                  .updateNoteContent(folderId: controller.text.trim());
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _showAddTagDialog(BuildContext context) {
    final tokens = NoteSyncTokens.of(context);
    final controller = TextEditingController();

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Add Tag'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'e.g. ideas, travel',
          ),
          onSubmitted: (val) {
            Navigator.pop(dialogContext);
            _addTag(val);
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(
              'Cancel',
              style: TextStyle(color: tokens.inkSecondary),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              _addTag(controller.text);
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  void _pickMedia([MediaLimits mediaLimits = MediaLimits.defaults]) async {
    final tokens = NoteSyncTokens.of(context);

    if (!mediaLimits.uploadsEnabled) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Uploads are temporarily unavailable.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final profile = ref.read(userProfileProvider).value;
    final configLimit =
        ref.read(storageConfigLimitProvider).valueOrNull ?? kDefaultMaxStorageBytes;
    if (profile != null &&
        profile.usedStorage >=
            effectiveStorageLimit(profile.maxStorage, configLimit)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'Warning: Cloud storage quota exceeded. Image/video uploads are disabled.',
          ),
          backgroundColor: tokens.danger,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      backgroundColor: tokens.surface,
      elevation: 0,
      builder: (sheetContext) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: Icon(Icons.image_outlined, color: tokens.inkPrimary),
              title: Text(
                'Attach Image',
                style: TextStyle(color: tokens.inkPrimary),
              ),
              onTap: () async {
                Navigator.pop(sheetContext);
                final XFile? picked = await _imagePicker.pickImage(
                  source: ImageSource.gallery,
                  maxWidth: 1600,
                  maxHeight: 1600,
                  imageQuality: 75,
                );
                if (picked != null) {
                  final compressedBytes = await File(picked.path).length();
                  if (compressedBytes > mediaLimits.maxFileBytes) {
                    if (mounted) {
                      final maxMb =
                          (mediaLimits.maxFileBytes / (1024 * 1024)).toStringAsFixed(0);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Image exceeds the $maxMb MB upload limit even after compression.',
                          ),
                          backgroundColor: tokens.danger,
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    }
                    return;
                  }
                  ref.read(noteEditorProvider.notifier).attachMedia(picked.path);
                }
              },
            ),
            if (kVideosEnabled && mediaLimits.videosEnabled)
              ListTile(
                leading: Icon(Icons.video_library_outlined, color: tokens.inkPrimary),
                title: Text(
                  'Attach Video',
                  style: TextStyle(color: tokens.inkPrimary),
                ),
                onTap: () async {
                  Navigator.pop(sheetContext);
                  final XFile? video =
                      await _imagePicker.pickVideo(source: ImageSource.gallery);
                  if (video != null) {
                    ref.read(noteEditorProvider.notifier).attachMedia(video.path);
                  }
                },
              ),
          ],
        ),
      ),
    );
  }

  void _confirmDelete(BuildContext context) {
    final tokens = NoteSyncTokens.of(context);

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Move to Trash?'),
        content: const Text(
          'This note will be moved to the trash. You can restore it later from the Trash screen.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(
              'Cancel',
              style: TextStyle(color: tokens.inkSecondary),
            ),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(dialogContext);
              final repo = sl<NoteRepository>();
              final noteId = ref.read(noteEditorProvider).note?.noteId;
              if (noteId != null) {
                final result = await repo.deleteNote(noteId);
                if (mounted) {
                  result.fold(
                    (_) {
                      ScaffoldMessenger.of(this.context).showSnackBar(
                        const SnackBar(
                          content: Text('Note moved to trash'),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                      Navigator.pop(this.context);
                    },
                    (failure) {
                      ScaffoldMessenger.of(this.context).showSnackBar(
                        SnackBar(
                          content: Text('Failed: ${failure.message}'),
                          backgroundColor: tokens.danger,
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    },
                  );
                }
              }
            },
            child: Text('Move to Trash', style: TextStyle(color: tokens.danger)),
          ),
        ],
      ),
    );
  }

  void _handleMenuAction(String action, WidgetRef ref, NoteEntity note) async {
    switch (action) {
      case 'lock':
        final isLocking = !note.isVault;
        if (isLocking) {
          final success =
              await ref.read(biometricProvider.notifier).authenticate();
          if (success) {
            ref
                .read(noteEditorProvider.notifier)
                .updateNoteContent(isVault: true);
            await ref.read(noteEditorProvider.notifier).save();
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Note locked in Private Vault'),
                  behavior: SnackBarBehavior.floating,
                ),
              );
              Navigator.pop(context);
            }
          }
        } else {
          final success =
              await ref.read(biometricProvider.notifier).authenticate();
          if (success) {
            ref
                .read(noteEditorProvider.notifier)
                .updateNoteContent(isVault: false);
            await ref.read(noteEditorProvider.notifier).save();
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Note unlocked from Private Vault'),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            }
          }
        }
        break;
      case 'share':
        final plainText = QuillHelper.toPlainText(note.body);
        final titleText = note.title.isNotEmpty ? note.title : 'Untitled';
        await Share.share('$titleText\n\n$plainText');
        break;
      case 'export_md':
        final plainText = QuillHelper.toPlainText(note.body);
        final titleText = note.title.isNotEmpty ? note.title : 'Untitled';
        final markdown = '# $titleText\n\n$plainText';
        await _exportFile(titleText, markdown, '.md');
        break;
      case 'export_txt':
        final plainText = QuillHelper.toPlainText(note.body);
        final titleText = note.title.isNotEmpty ? note.title : 'Untitled';
        final content = '$titleText\n\n$plainText';
        await _exportFile(titleText, content, '.txt');
        break;
      case 'public_share':
        _showPublicLinkDialog(context, ref, note);
        break;
      case 'delete':
        _confirmDelete(context);
        break;
    }
  }

  void _showPublicLinkDialog(
    BuildContext context,
    WidgetRef ref,
    NoteEntity note,
  ) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return Consumer(
          builder: (context, ref, child) {
            final tokens = NoteSyncTokens.of(context);
            final editorState = ref.watch(noteEditorProvider);
            final currentNote = editorState.note ?? note;
            final isSaving = editorState.isSaving;

            final workerUrl = dotenv.env['CLOUDFLARE_WORKER_URL'] ??
                'https://your-worker-url.workers.dev';
            final publicUrl = '$workerUrl/public/note/${currentNote.publicUrlId}';

            return AlertDialog(
              title: const Text('Public Web Link'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Generating a public link uploads a decrypted copy of this note to a secure Cloudflare endpoint, allowing anyone with the link to view it.',
                    style: TextStyle(fontSize: 13, color: tokens.inkSecondary),
                  ),
                  const SizedBox(height: 16),
                  if (currentNote.isPublic) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: tokens.subtleFill,
                        borderRadius: BorderRadius.circular(NoteSyncRadii.input),
                        border: Border.all(
                          color: tokens.border,
                          width: NoteSyncBorders.hairlineWidth,
                        ),
                      ),
                      child: SelectableText(
                        publicUrl,
                        style: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 12,
                          color: tokens.inkPrimary,
                        ),
                      ),
                    ),
                  ] else ...[
                    Row(
                      children: [
                        Icon(
                          Icons.lock_outline_rounded,
                          color: tokens.inkMuted,
                          size: 16,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Sharing is currently disabled',
                          style: TextStyle(fontSize: 13, color: tokens.inkMuted),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
              actions: [
                if (isSaving)
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                    child: Center(
                      child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                  )
                else if (currentNote.isPublic)
                  SizedBox(
                    width: double.infinity,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            elevation: 0,
                            shadowColor: Colors.transparent,
                            surfaceTintColor: Colors.transparent,
                            backgroundColor: tokens.accent,
                            foregroundColor: tokens.onAccent,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(NoteSyncRadii.input),
                            ),
                          ),
                          onPressed: () async {
                            await Clipboard.setData(
                              ClipboardData(text: publicUrl),
                            );
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Link copied to clipboard'),
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            }
                          },
                          child: const Text(
                            'Copy Link',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                        const SizedBox(height: NoteSyncSpacing.xs),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            TextButton(
                              style: TextButton.styleFrom(
                                foregroundColor: tokens.danger,
                              ),
                              onPressed: () async {
                                await ref
                                    .read(noteEditorProvider.notifier)
                                    .unpublishNote();
                              },
                              child: const Text('Disable Link'),
                            ),
                            TextButton(
                              style: TextButton.styleFrom(
                                foregroundColor: tokens.inkSecondary,
                              ),
                              onPressed: () => Navigator.pop(dialogContext),
                              child: const Text('Close'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  )
                else ...[
                  TextButton(
                    style: TextButton.styleFrom(
                      foregroundColor: tokens.inkSecondary,
                    ),
                    onPressed: () => Navigator.pop(dialogContext),
                    child: const Text('Close'),
                  ),
                  ElevatedButton(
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
                    onPressed: () async {
                      await ref.read(noteEditorProvider.notifier).publishNote();
                    },
                    child: const Text('Enable Link'),
                  ),
                ],
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _exportFile(
    String title,
    String content,
    String extension,
  ) async {
    final tokens = NoteSyncTokens.of(context);
    try {
      final directory = await getTemporaryDirectory();
      final safeTitle =
          title.replaceAll(RegExp(r'[^\w\s\-]'), '').trim().replaceAll(' ', '_');
      final filename =
          '${safeTitle}_${DateTime.now().millisecondsSinceEpoch}$extension';
      final file = File('${directory.path}/$filename');
      await file.writeAsString(content);

      final xFile = XFile(file.path);
      await Share.shareXFiles([xFile], text: 'Exported Note: $title');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Export failed: $e'),
            backgroundColor: tokens.danger,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  void _pickReminder(BuildContext context, NoteEntity note) async {
    final tokens = NoteSyncTokens.of(context);

    if (note.reminderAt != null) {
      final r = note.reminderAt!;
      final formattedTime =
          '${r.day}/${r.month}/${r.year} ${r.hour.toString().padLeft(2, '0')}:${r.minute.toString().padLeft(2, '0')}';
      showDialog(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Manage Reminder'),
          content: Text('A reminder is currently set for:\n$formattedTime'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                ref
                    .read(noteEditorProvider.notifier)
                    .updateNoteContent(clearReminder: true);
                ref.read(noteEditorProvider.notifier).save();
              },
              child: Text(
                'Remove Reminder',
                style: TextStyle(color: tokens.danger),
              ),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                _selectDateTime(context, note);
              },
              child: const Text('Change Time'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    } else {
      _selectDateTime(context, note);
    }
  }

  void _selectDateTime(BuildContext context, NoteEntity note) async {
    final tokens = NoteSyncTokens.of(context);
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );

    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: this.context,
      initialTime: TimeOfDay.fromDateTime(now.add(const Duration(minutes: 5))),
    );

    if (time == null) return;

    final selectedDateTime = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );

    if (selectedDateTime.isBefore(DateTime.now())) {
      if (mounted) {
        ScaffoldMessenger.of(this.context).showSnackBar(
          SnackBar(
            content: const Text('Please select a future date and time'),
            backgroundColor: tokens.danger,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return;
    }

    ref
        .read(noteEditorProvider.notifier)
        .updateNoteContent(reminderAt: selectedDateTime);
    ref.read(noteEditorProvider.notifier).save();

    if (mounted) {
      ScaffoldMessenger.of(this.context).showSnackBar(
        const SnackBar(
          content: Text('Reminder set successfully'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _onEditorStateChanged() {
    final trigger = _checkAutocompleteTrigger();
    if (trigger?.trigger != _activeTrigger?.trigger ||
        trigger?.query != _activeTrigger?.query) {
      setState(() {
        _activeTrigger = trigger;
      });
    }
  }

  AutocompleteTrigger? _checkAutocompleteTrigger() {
    if (_quillController == null) return null;
    final selection = _quillController!.selection;
    if (!selection.isCollapsed) return null;

    final cursor = selection.extentOffset;
    if (cursor <= 0) return null;

    final plainText = _quillController!.document.toPlainText();
    final startInspect = cursor > 30 ? cursor - 30 : 0;
    final textToInspect = plainText.substring(startInspect, cursor);

    final doubleBracketRegExp = RegExp(r'\[\[([^\]]*)$');
    final doubleBracketMatch = doubleBracketRegExp.firstMatch(textToInspect);
    if (doubleBracketMatch != null) {
      final query = doubleBracketMatch.group(1) ?? '';
      final triggerOffset = textToInspect.indexOf('[[');
      return AutocompleteTrigger(
        trigger: '[[',
        query: query,
        startIndex: startInspect + triggerOffset,
      );
    }

    final atRegExp = RegExp(r'@([a-zA-Z0-9\s]*)$');
    final atMatch = atRegExp.firstMatch(textToInspect);
    if (atMatch != null) {
      final query = atMatch.group(1) ?? '';
      final triggerOffset = textToInspect.lastIndexOf('@');
      if (triggerOffset == 0 ||
          RegExp(r'\s').hasMatch(textToInspect[triggerOffset - 1])) {
        return AutocompleteTrigger(
          trigger: '@',
          query: query,
          startIndex: startInspect + triggerOffset,
        );
      }
    }

    return null;
  }

  void _insertNoteLink(NoteEntity targetNote) {
    if (_activeTrigger == null) return;

    final trigger = _activeTrigger!;
    final linkText =
        targetNote.title.isNotEmpty ? targetNote.title : 'Untitled Note';
    final replaceIndex = trigger.startIndex;
    final replaceLength = trigger.trigger.length + trigger.query.length;

    _quillController!.replaceText(
      replaceIndex,
      replaceLength,
      linkText,
      null,
    );

    _quillController!.formatText(
      replaceIndex,
      linkText.length,
      LinkAttribute('notesync://notes/${targetNote.noteId}'),
    );

    _quillController!.updateSelection(
      TextSelection.collapsed(offset: replaceIndex + linkText.length),
      ChangeSource.local,
    );

    setState(() {
      _activeTrigger = null;
    });
  }

  void _openLinkedNote(
    BuildContext context,
    WidgetRef ref,
    String noteId,
  ) async {
    final tokens = NoteSyncTokens.of(context);
    final repo = sl<NoteRepository>();
    final result = await repo.getNoteById(noteId);
    result.fold(
      (note) {
        if (note != null) {
          if (context.mounted) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => NoteEditorScreen(note: note),
              ),
            );
          }
        } else if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Linked note does not exist or was deleted'),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      },
      (failure) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to load linked note: ${failure.message}'),
              backgroundColor: tokens.danger,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = NoteSyncTokens.of(context);
    final editorState = ref.watch(noteEditorProvider);
    final note = editorState.note;
    final notesAsync = ref.watch(notesStreamProvider);

    List<NoteEntity> matchingNotes = [];
    if (_activeTrigger != null) {
      final query = _activeTrigger!.query.toLowerCase().trim();
      notesAsync.whenData((allNotes) {
        matchingNotes = allNotes.where((n) {
          if (n.noteId == note?.noteId) return false;
          final title = n.title.toLowerCase();
          final plainBody = QuillHelper.toPlainText(n.body).toLowerCase();
          return title.contains(query) || plainBody.contains(query);
        }).toList();
      });
    }

    final backlinks = <NoteEntity>[];
    if (note != null) {
      notesAsync.whenData((allNotes) {
        for (final n in allNotes) {
          if (n.noteId == note.noteId) continue;
          if (n.body.contains('notesync://notes/${note.noteId}')) {
            backlinks.add(n);
          }
        }
      });
    }

    ref.listen<String?>(
      noteEditorProvider.select((s) => s.error),
      (previous, next) {
        if (next != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(next),
              backgroundColor: tokens.danger,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      },
    );

    if (!_initialized || note == null || _quillController == null) {
      return Scaffold(
        backgroundColor: tokens.surface,
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final hasFolder = note.folderId != null && note.folderId!.trim().isNotEmpty;

    return Scaffold(
      backgroundColor: tokens.surface,
      appBar: AppBar(
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        backgroundColor: tokens.surface,
        titleSpacing: 0,
        title: Text(
          editorState.isSaving ? 'Saving…' : 'Saved',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: tokens.inkMuted,
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(
              note.isPinned ? Icons.push_pin_rounded : Icons.push_pin_outlined,
              size: 21,
              color: note.isPinned ? tokens.accent : tokens.inkPrimary,
            ),
            tooltip: note.isPinned ? 'Unpin' : 'Pin',
            onPressed: () {
              ref
                  .read(noteEditorProvider.notifier)
                  .updateNoteContent(isPinned: !note.isPinned);
            },
          ),
          IconButton(
            icon: Icon(
              note.reminderAt != null
                  ? Icons.notifications_active_outlined
                  : Icons.notifications_none_outlined,
              size: 21,
              color: note.reminderAt != null ? tokens.accent : tokens.inkPrimary,
            ),
            tooltip: note.reminderAt != null ? 'Manage Reminder' : 'Set Reminder',
            onPressed: () => _pickReminder(context, note),
          ),
          Builder(
            builder: (context) {
              final mediaLimits =
                  ref.watch(mediaLimitsProvider).valueOrNull ?? MediaLimits.defaults;
              final uploadsEnabled = mediaLimits.uploadsEnabled;
              return IconButton(
                icon: Icon(
                  Icons.attachment_rounded,
                  size: 21,
                  color: uploadsEnabled ? tokens.inkPrimary : tokens.inkMuted,
                ),
                tooltip: uploadsEnabled
                    ? 'Attach Media'
                    : 'Uploads are temporarily unavailable',
                onPressed: uploadsEnabled ? () => _pickMedia(mediaLimits) : null,
              );
            },
          ),
          PopupMenuButton<String>(
            icon: Icon(Icons.more_vert_rounded, size: 21, color: tokens.inkPrimary),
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
            onSelected: (value) => _handleMenuAction(value, ref, note),
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'lock',
                child: Row(
                  children: [
                    Icon(
                      note.isVault
                          ? Icons.lock_open_rounded
                          : Icons.lock_outline_rounded,
                      size: 19,
                      color: tokens.inkSecondary,
                    ),
                    const SizedBox(width: 10),
                    Text(note.isVault ? 'Unlock Note' : 'Lock Note'),
                  ],
                ),
              ),
              const PopupMenuDivider(),
              PopupMenuItem(
                value: 'share',
                child: Row(
                  children: [
                    Icon(Icons.share_outlined, size: 19, color: tokens.inkSecondary),
                    const SizedBox(width: 10),
                    const Text('Share Text'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'export_md',
                child: Row(
                  children: [
                    Icon(
                      Icons.description_outlined,
                      size: 19,
                      color: tokens.inkSecondary,
                    ),
                    const SizedBox(width: 10),
                    const Text('Export as Markdown (.md)'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'export_txt',
                child: Row(
                  children: [
                    Icon(
                      Icons.text_snippet_outlined,
                      size: 19,
                      color: tokens.inkSecondary,
                    ),
                    const SizedBox(width: 10),
                    const Text('Export as Plain Text (.txt)'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'public_share',
                child: Row(
                  children: [
                    Icon(
                      Icons.public_rounded,
                      size: 19,
                      color: tokens.inkSecondary,
                    ),
                    const SizedBox(width: 10),
                    const Text('Public Web Link'),
                  ],
                ),
              ),
              if (widget.note != null) ...[
                const PopupMenuDivider(),
                PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(Icons.delete_outline_rounded, size: 19, color: tokens.danger),
                      const SizedBox(width: 10),
                      Text(
                        'Move to Trash',
                        style: TextStyle(color: tokens.danger),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
          IconButton(
            icon: Icon(Icons.check_rounded, size: 22, color: tokens.inkPrimary),
            tooltip: 'Done',
            onPressed: () async {
              await ref.read(noteEditorProvider.notifier).save();
              if (mounted) Navigator.pop(this.context);
            },
          ),
        ],
      ),
      body: Column(
        children: [
          if (editorState.isUploadingMedia)
            Column(
              children: [
                LinearProgressIndicator(
                  value: editorState.uploadProgress,
                  minHeight: 2,
                  color: tokens.accent,
                  backgroundColor: tokens.subtleFill,
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4.0),
                  child: Text(
                    'Uploading image… ${(editorState.uploadProgress * 100).toInt()}%',
                    style: TextStyle(
                      fontSize: 11,
                      color: tokens.accent,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                NoteSyncSpacing.xl,
                NoteSyncSpacing.sm,
                NoteSyncSpacing.xl,
                NoteSyncSpacing.xxl,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _titleController,
                    onChanged: (val) => ref
                        .read(noteEditorProvider.notifier)
                        .updateNoteContent(title: val),
                    maxLines: null,
                    textCapitalization: TextCapitalization.sentences,
                    style: TextStyle(
                      fontSize: NoteSyncTypography.noteTitleSize,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.3,
                      color: tokens.inkPrimary,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Title',
                      hintStyle: TextStyle(
                        color: tokens.inkMuted,
                        fontWeight: FontWeight.w700,
                      ),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      filled: false,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  const SizedBox(height: NoteSyncSpacing.md),
                  Wrap(
                    spacing: NoteSyncSpacing.sm,
                    runSpacing: NoteSyncSpacing.sm,
                    children: [
                      _MetaPill(
                        icon: Icons.folder_outlined,
                        label: hasFolder ? note.folderId! : '+ Folder',
                        isActive: hasFolder,
                        onTap: () => _showFolderDialog(context, note),
                      ),
                      ...note.tags.map(
                        (tag) => _MetaPill(
                          label: '#$tag',
                          isActive: true,
                          trailingIcon: Icons.close_rounded,
                          onTap: () => _removeTag(tag),
                        ),
                      ),
                      _MetaPill(
                        label: '+ Tag',
                        isActive: false,
                        onTap: () => _showAddTagDialog(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: NoteSyncSpacing.lg),
                  Divider(
                    color: tokens.border,
                    height: NoteSyncBorders.hairlineWidth,
                  ),
                  const SizedBox(height: NoteSyncSpacing.lg),
                  if (note.mediaUrls.isNotEmpty) ...[
                    SizedBox(
                      height: 116,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount: note.mediaUrls.length,
                        itemBuilder: (context, index) {
                          final url = note.mediaUrls[index];
                          final isVideo = url.endsWith('.mp4') ||
                              url.endsWith('.mov') ||
                              url.endsWith('.avi');

                          return Stack(
                            children: [
                              GestureDetector(
                                onTap: () {
                                  if (isVideo) {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            FullScreenVideoPlayer(videoUrl: url),
                                      ),
                                    );
                                  } else {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            FullScreenImageViewer(imageUrl: url),
                                      ),
                                    );
                                  }
                                },
                                child: Hero(
                                  tag: url,
                                  child: Container(
                                    width: 116,
                                    height: 108,
                                    margin: const EdgeInsets.only(
                                      right: NoteSyncSpacing.sm,
                                      top: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: tokens.subtleFill,
                                      borderRadius: BorderRadius.circular(
                                        NoteSyncRadii.input,
                                      ),
                                      border: Border.all(
                                        color: tokens.border,
                                        width: NoteSyncBorders.hairlineWidth,
                                      ),
                                    ),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(
                                        NoteSyncRadii.input - 1,
                                      ),
                                      child: isVideo
                                          ? Center(
                                              child: Icon(
                                                Icons.play_circle_outline_rounded,
                                                size: 36,
                                                color: tokens.inkSecondary,
                                              ),
                                            )
                                          : Image.network(
                                              optimizeCloudinaryUrl(url, width: 400),
                                              width: 116,
                                              height: 108,
                                              fit: BoxFit.cover,
                                              loadingBuilder:
                                                  (context, child, loadingProgress) {
                                                if (loadingProgress == null) {
                                                  return child;
                                                }
                                                return Center(
                                                  child: SizedBox(
                                                    width: 22,
                                                    height: 22,
                                                    child:
                                                        CircularProgressIndicator(
                                                      strokeWidth: 2,
                                                      color: tokens.inkMuted,
                                                      value: loadingProgress
                                                                  .expectedTotalBytes !=
                                                              null
                                                          ? loadingProgress
                                                                  .cumulativeBytesLoaded /
                                                              loadingProgress
                                                                  .expectedTotalBytes!
                                                          : null,
                                                    ),
                                                  ),
                                                );
                                              },
                                              errorBuilder:
                                                  (context, error, stackTrace) =>
                                                      Center(
                                                child: Column(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment.center,
                                                  children: [
                                                    Icon(
                                                      Icons.broken_image_outlined,
                                                      size: 24,
                                                      color: tokens.inkMuted,
                                                    ),
                                                    const SizedBox(height: 4),
                                                    Text(
                                                      'Unavailable',
                                                      style: TextStyle(
                                                        fontSize: 11,
                                                        color: tokens.inkMuted,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                    ),
                                  ),
                                ),
                              ),
                              Positioned(
                                top: 0,
                                right: 2,
                                child: GestureDetector(
                                  onTap: () => ref
                                      .read(noteEditorProvider.notifier)
                                      .removeMedia(url),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: tokens.surface,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: tokens.border,
                                        width: NoteSyncBorders.hairlineWidth,
                                      ),
                                    ),
                                    padding: const EdgeInsets.all(4),
                                    child: Icon(
                                      Icons.close_rounded,
                                      size: 14,
                                      color: tokens.inkPrimary,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: NoteSyncSpacing.lg),
                  ],
                  QuillEditor.basic(
                    controller: _quillController!,
                    focusNode: _editorFocusNode,
                    config: QuillEditorConfig(
                      placeholder: 'Start writing…',
                      expands: false,
                      scrollable: false,
                      padding: EdgeInsets.zero,
                      customStyles: DefaultStyles(
                        paragraph: DefaultTextBlockStyle(
                          TextStyle(
                            fontSize: 16.5,
                            height: NoteSyncTypography.editorBodyLineHeight,
                            color: tokens.inkPrimary,
                          ),
                          HorizontalSpacing.zero,
                          const VerticalSpacing(6, 0),
                          VerticalSpacing.zero,
                          null,
                        ),
                        placeHolder: DefaultTextBlockStyle(
                          TextStyle(
                            fontSize: 16.5,
                            height: NoteSyncTypography.editorBodyLineHeight,
                            color: tokens.inkMuted,
                          ),
                          HorizontalSpacing.zero,
                          VerticalSpacing.zero,
                          VerticalSpacing.zero,
                          null,
                        ),
                      ),
                      linkActionPickerDelegate: (context, link, node) async {
                        if (link.startsWith('notesync://notes/')) {
                          final noteId = link.split('notesync://notes/')[1];
                          _openLinkedNote(context, ref, noteId);
                          return LinkMenuAction.none;
                        }
                        return LinkMenuAction.launch;
                      },
                    ),
                  ),
                  if (backlinks.isNotEmpty) ...[
                    const SizedBox(height: NoteSyncSpacing.xxl),
                    Divider(
                      color: tokens.border,
                      height: NoteSyncBorders.hairlineWidth,
                    ),
                    const SizedBox(height: NoteSyncSpacing.md),
                    Text(
                      'BACKLINKS',
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                    const SizedBox(height: NoteSyncSpacing.sm),
                    Wrap(
                      spacing: NoteSyncSpacing.sm,
                      runSpacing: NoteSyncSpacing.sm,
                      children: backlinks
                          .map(
                            (blNote) => _MetaPill(
                              icon: Icons.link_rounded,
                              label: blNote.title.isNotEmpty
                                  ? blNote.title
                                  : 'Untitled',
                              isActive: false,
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        NoteEditorScreen(note: blNote),
                                  ),
                                );
                              },
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (_activeTrigger != null && matchingNotes.isNotEmpty)
            Container(
              margin: const EdgeInsets.symmetric(
                horizontal: NoteSyncSpacing.xl,
                vertical: NoteSyncSpacing.sm,
              ),
              constraints: const BoxConstraints(maxHeight: 160),
              decoration: BoxDecoration(
                color: tokens.surface,
                borderRadius: BorderRadius.circular(NoteSyncRadii.card),
                border: Border.all(
                  color: tokens.border,
                  width: NoteSyncBorders.hairlineWidth,
                ),
              ),
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: matchingNotes.length,
                separatorBuilder: (_, __) => Divider(
                  color: tokens.border,
                  height: NoteSyncBorders.hairlineWidth,
                ),
                itemBuilder: (context, index) {
                  final target = matchingNotes[index];
                  return ListTile(
                    dense: true,
                    leading: Icon(
                      Icons.link_rounded,
                      size: 16,
                      color: tokens.inkMuted,
                    ),
                    title: Text(
                      target.title.isNotEmpty ? target.title : 'Untitled Note',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: tokens.inkPrimary,
                      ),
                    ),
                    subtitle: target.folderId != null &&
                            target.folderId!.isNotEmpty
                        ? Text(
                            target.folderId!,
                            style: TextStyle(
                              fontSize: 11,
                              color: tokens.inkMuted,
                            ),
                          )
                        : null,
                    onTap: () => _insertNoteLink(target),
                  );
                },
              ),
            ),
          SafeArea(
            top: false,
            child: Container(
              decoration: BoxDecoration(
                color: tokens.surface,
                border: Border(
                  top: BorderSide(
                    color: tokens.border,
                    width: NoteSyncBorders.hairlineWidth,
                  ),
                ),
              ),
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: QuillSimpleToolbar(
                controller: _quillController!,
                config: QuillSimpleToolbarConfig(
                  multiRowsDisplay: false,
                  showAlignmentButtons: false,
                  showFontFamily: false,
                  showFontSize: false,
                  showHeaderStyle: false,
                  showListCheck: true,
                  showCodeBlock: false,
                  showIndent: false,
                  showSearchButton: false,
                  showSubscript: false,
                  showSuperscript: false,
                  showColorButton: false,
                  showBackgroundColorButton: false,
                  showClearFormat: false,
                  showInlineCode: false,
                  showQuote: false,
                  showDirection: false,
                  showDividers: false,
                  showSmallButton: false,
                  showRedo: false,
                  showUndo: false,
                  buttonOptions: QuillSimpleToolbarButtonOptions(
                    base: QuillToolbarBaseButtonOptions(
                      iconTheme: QuillIconTheme(
                        iconButtonSelectedData: IconButtonData(
                          style: IconButton.styleFrom(
                            backgroundColor:
                                tokens.accent.withValues(alpha: 0.14),
                            foregroundColor: tokens.accent,
                          ),
                        ),
                        iconButtonUnselectedData: IconButtonData(
                          style: IconButton.styleFrom(
                            foregroundColor: tokens.inkSecondary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MetaPill extends StatelessWidget {
  final String label;
  final IconData? icon;
  final IconData? trailingIcon;
  final bool isActive;
  final VoidCallback onTap;

  const _MetaPill({
    required this.label,
    required this.isActive,
    required this.onTap,
    this.icon,
    this.trailingIcon,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = NoteSyncTokens.of(context);
    final bgColor = isActive ? tokens.subtleFill : tokens.surface;
    final fgColor = isActive ? tokens.inkPrimary : tokens.inkMuted;

    return Material(
      color: bgColor,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(NoteSyncRadii.pill),
        side: BorderSide(
          color: tokens.border,
          width: NoteSyncBorders.hairlineWidth,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(NoteSyncRadii.pill),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 13, color: fgColor),
                const SizedBox(width: 5),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: isActive ? FontWeight.w500 : FontWeight.w400,
                  color: fgColor,
                ),
              ),
              if (trailingIcon != null) ...[
                const SizedBox(width: 4),
                Icon(trailingIcon, size: 13, color: tokens.inkMuted),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class FullScreenImageViewer extends StatelessWidget {
  final String imageUrl;

  const FullScreenImageViewer({super.key, required this.imageUrl});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.close_rounded, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Center(
        child: InteractiveViewer(
          clipBehavior: Clip.none,
          maxScale: 4.0,
          child: Hero(
            tag: imageUrl,
            child: Image.network(
              optimizeCloudinaryUrl(imageUrl),
              fit: BoxFit.contain,
              loadingBuilder: (context, child, loadingProgress) {
                if (loadingProgress == null) return child;
                return const Center(
                  child: CircularProgressIndicator(color: Colors.white),
                );
              },
              errorBuilder: (context, error, stackTrace) => Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.broken_image_outlined,
                      size: 48,
                      color: Colors.grey.shade400,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Image unavailable',
                      style: TextStyle(
                        color: Colors.grey.shade400,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class FullScreenVideoPlayer extends StatefulWidget {
  final String videoUrl;

  const FullScreenVideoPlayer({super.key, required this.videoUrl});

  @override
  State<FullScreenVideoPlayer> createState() => _FullScreenVideoPlayerState();
}

class _FullScreenVideoPlayerState extends State<FullScreenVideoPlayer> {
  late VideoPlayerController _controller;
  bool _initialized = false;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.networkUrl(Uri.parse(widget.videoUrl))
      ..initialize().then((_) {
        setState(() {
          _initialized = true;
        });
        _controller.play();
      }).catchError((_) {
        setState(() {
          _hasError = true;
        });
      });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.close_rounded, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Center(
        child: _hasError
            ? const Text(
                'Failed to play video',
                style: TextStyle(color: Colors.white),
              )
            : !_initialized
                ? const CircularProgressIndicator(color: Colors.white)
                : AspectRatio(
                    aspectRatio: _controller.value.aspectRatio,
                    child: Stack(
                      alignment: Alignment.bottomCenter,
                      children: [
                        Hero(
                          tag: widget.videoUrl,
                          child: VideoPlayer(_controller),
                        ),
                        _ControlsOverlay(controller: _controller),
                        VideoProgressIndicator(
                          _controller,
                          allowScrubbing: true,
                          colors: const VideoProgressColors(
                            playedColor: Colors.white,
                            bufferedColor: Colors.white38,
                            backgroundColor: Colors.white12,
                          ),
                        ),
                      ],
                    ),
                  ),
      ),
    );
  }
}

class _ControlsOverlay extends StatefulWidget {
  const _ControlsOverlay({required this.controller});

  final VideoPlayerController controller;

  @override
  State<_ControlsOverlay> createState() => _ControlsOverlayState();
}

class _ControlsOverlayState extends State<_ControlsOverlay> {
  @override
  Widget build(BuildContext context) {
    return Stack(
      children: <Widget>[
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 50),
          reverseDuration: const Duration(milliseconds: 200),
          child: widget.controller.value.isPlaying
              ? const SizedBox.shrink()
              : Container(
                  color: Colors.black26,
                  child: const Center(
                    child: Icon(
                      Icons.play_arrow_rounded,
                      color: Colors.white,
                      size: 72.0,
                      semanticLabel: 'Play',
                    ),
                  ),
                ),
        ),
        GestureDetector(
          onTap: () {
            setState(() {
              widget.controller.value.isPlaying
                  ? widget.controller.pause()
                  : widget.controller.play();
            });
          },
        ),
      ],
    );
  }
}

class AutocompleteTrigger {
  final String trigger;
  final String query;
  final int startIndex;

  AutocompleteTrigger({
    required this.trigger,
    required this.query,
    required this.startIndex,
  });
}
