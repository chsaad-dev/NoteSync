import 'package:flutter/material.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/quill_helper.dart';
import '../../domain/entities/note_entity.dart';

class NoteCard extends StatelessWidget {
  final NoteEntity note;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  const NoteCard({
    super.key,
    required this.note,
    required this.onTap,
    this.onLongPress,
  });

  String _formatRelativeDate(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.isNegative || diff.inMinutes < 1) return 'Now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m';
    if (diff.inHours < 24) return '${diff.inHours}h';
    if (diff.inDays < 7) return '${diff.inDays}d';
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${months[date.month - 1]} ${date.day}';
  }

  @override
  Widget build(BuildContext context) {
    final tokens = NoteSyncTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final plainBody = QuillHelper.toPlainText(note.body);
    final hasTitle = note.title.trim().isNotEmpty;
    final hasFolder = note.folderId != null && note.folderId!.trim().isNotEmpty;
    final hasMedia = note.mediaUrls.isNotEmpty;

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
        onTap: onTap,
        onLongPress: onLongPress,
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
                      style: textTheme.titleMedium?.copyWith(
                        color: hasTitle ? tokens.inkPrimary : tokens.inkMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (note.isPinned) ...[
                    const SizedBox(width: 6),
                    Padding(
                      padding: const EdgeInsets.only(top: 2.0),
                      child: Icon(
                        Icons.push_pin_rounded,
                        size: 15,
                        color: tokens.accent,
                      ),
                    ),
                  ],
                ],
              ),
              if (plainBody.isNotEmpty) ...[
                const SizedBox(height: NoteSyncSpacing.sm),
                Text(
                  plainBody,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodyMedium?.copyWith(
                    color: tokens.inkSecondary,
                    fontSize: 13.5,
                    height: 1.45,
                  ),
                ),
              ],
              const SizedBox(height: NoteSyncSpacing.md),
              Row(
                children: [
                  if (hasFolder)
                    Expanded(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.folder_outlined,
                            size: 12,
                            color: tokens.inkMuted,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              note.folderId!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.bodySmall?.copyWith(
                                color: tokens.inkMuted,
                                fontSize: 11.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    const Spacer(),
                  if (hasMedia) ...[
                    if (hasFolder) const SizedBox(width: 8),
                    Icon(
                      Icons.attach_file_rounded,
                      size: 12,
                      color: tokens.inkMuted,
                    ),
                    const SizedBox(width: 2),
                    Text(
                      '${note.mediaUrls.length}',
                      style: textTheme.bodySmall?.copyWith(
                        color: tokens.inkMuted,
                        fontSize: 11.5,
                      ),
                    ),
                    const SizedBox(width: 8),
                  ] else if (hasFolder)
                    const SizedBox(width: 8),
                  Text(
                    _formatRelativeDate(note.updatedAt),
                    style: textTheme.bodySmall?.copyWith(
                      color: tokens.inkMuted,
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
