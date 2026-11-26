import 'package:flutter/material.dart';
import '../../core/theme/app_tokens.dart';

class FilterPillBar extends StatelessWidget {
  final List<String> tags;
  final String? selectedTag;
  final ValueChanged<String?> onSelectTag;
  final String? selectedFolder;
  final VoidCallback? onClearFolder;

  const FilterPillBar({
    super.key,
    required this.tags,
    required this.selectedTag,
    required this.onSelectTag,
    this.selectedFolder,
    this.onClearFolder,
  });

  @override
  Widget build(BuildContext context) {
    final hasFolder = selectedFolder != null && selectedFolder!.isNotEmpty;
    if (tags.isEmpty && !hasFolder) {
      return const SizedBox.shrink();
    }

    return SizedBox(
      height: 36,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
          horizontal: NoteSyncSpacing.pageHorizontal,
        ),
        children: [
          if (hasFolder) ...[
            _FilterPill(
              label: selectedFolder!,
              icon: Icons.folder_outlined,
              trailingIcon: Icons.close_rounded,
              isSelected: true,
              onTap: onClearFolder ?? () {},
            ),
            const SizedBox(width: NoteSyncSpacing.sm),
          ],
          if (tags.isNotEmpty) ...[
            _FilterPill(
              label: 'All',
              isSelected: selectedTag == null,
              onTap: () => onSelectTag(null),
            ),
            const SizedBox(width: NoteSyncSpacing.sm),
            ...tags.map((tag) {
              final isSelected = selectedTag == tag;
              return Padding(
                padding: const EdgeInsets.only(right: NoteSyncSpacing.sm),
                child: _FilterPill(
                  label: '#$tag',
                  isSelected: isSelected,
                  onTap: () => onSelectTag(isSelected ? null : tag),
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final IconData? icon;
  final IconData? trailingIcon;
  final bool isSelected;
  final VoidCallback onTap;

  const _FilterPill({
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.icon,
    this.trailingIcon,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = NoteSyncTokens.of(context);
    final fillColor = isSelected
        ? tokens.accent.withValues(alpha: 0.12)
        : tokens.surface;
    final borderColor = isSelected ? tokens.accent : tokens.border;
    final textColor = isSelected ? tokens.accent : tokens.inkSecondary;

    return Material(
      color: fillColor,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(NoteSyncRadii.pill),
        side: BorderSide(
          color: borderColor,
          width: NoteSyncBorders.hairlineWidth,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(NoteSyncRadii.pill),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 14, color: textColor),
                const SizedBox(width: 5),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                  color: textColor,
                ),
              ),
              if (trailingIcon != null) ...[
                const SizedBox(width: 5),
                Icon(trailingIcon, size: 14, color: textColor),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
