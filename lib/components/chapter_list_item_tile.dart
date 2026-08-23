import 'package:flutter/material.dart';
import 'package:light_novel_reader_client/extensions/context_extensions.dart';
import 'package:light_novel_reader_client/utils/design_tokens.dart';
import 'package:light_novel_reader_client/utils/spacing.dart';
import 'package:light_novel_reader_client/utils/text_styles.dart';

class ChapterListItemTile extends StatelessWidget {
  final String title;
  final double? position;
  final bool selected;
  final bool isChecked;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  const ChapterListItemTile({
    super.key,
    required this.title,
    this.position,
    this.selected = false,
    this.isChecked = false,
    this.onTap,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final isDesktop = context.isTabletOrDesktop;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: Spacing.sm, vertical: Spacing.xxs),
      decoration: BoxDecoration(
        borderRadius: DesignTokens.radiusMedium,
        color: isChecked
            ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.15)
            : (selected ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.1) : Colors.transparent),
        border: Border.all(
          color: isChecked
              ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.5)
              : (selected ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.3) : Colors.transparent),
          width: 1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          borderRadius: DesignTokens.radiusMedium,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: Spacing.md,
              vertical: Spacing.sm,
            ),
            child: Row(
              children: [
                if (isChecked || selected)
                  SizedBox(
                    width: 20,
                    height: 20,
                    child: Icon(
                      isChecked ? Icons.check_circle : Icons.radio_button_unchecked_outlined,
                      size: 20,
                      color: isChecked
                          ? Theme.of(context).colorScheme.primary
                          : Theme.of(context).colorScheme.primary.withValues(alpha: 0.6),
                    ),
                  ),
                if (!isChecked && !selected) const SizedBox(width: 20),
                const SizedBox(width: Spacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyles.bodyMedium(context).copyWith(
                          fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                          color: (position != null && position == 1.0)
                              ? Theme.of(context).colorScheme.onSurfaceVariant
                              : (selected ? Theme.of(context).colorScheme.onSurface : Theme.of(context).colorScheme.onSurface),
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (position != null) ...[
                        const SizedBox(height: Spacing.xxs),
                        Row(
                          children: [
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(DesignTokens.radiusXs),
                                child: LinearProgressIndicator(
                                  value: position,
                                  minHeight: 4,
                                  backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    isChecked
                                        ? Theme.of(context).colorScheme.primary
                                        : Theme.of(context).colorScheme.primary.withValues(alpha: 0.6),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: Spacing.sm),
                            Text(
                              '${(position! * 100).toStringAsFixed(2)}%',
                              style: TextStyles.labelSmall(context).copyWith(
                                color: isChecked
                                    ? Theme.of(context).colorScheme.primary
                                    : Theme.of(context).colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: Spacing.sm),
                if (position != null && position == 1.0)
                  Icon(
                    Icons.check_circle_rounded,
                    size: 20,
                    color: isChecked
                        ? Theme.of(context).colorScheme.primary
                        : isDark
                            ? const Color(0xFF4CAF50).withValues(alpha: 0.7)
                            : const Color(0xFF4CAF50),
                  )
                else if (position != null && position != 0.0)
                  SizedBox(
                    width: 20,
                    height: 20,
                    child: Icon(
                      Icons.play_circle_outline_rounded,
                      size: 20,
                      color: Theme.of(context).colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
                    ),
                  )
                else
                  SizedBox(
                    width: 20,
                    height: 20,
                    child: Spacer(),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
