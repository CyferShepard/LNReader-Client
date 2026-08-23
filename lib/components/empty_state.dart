import 'package:flutter/material.dart';
import 'package:light_novel_reader_client/themes/app_theme.dart';
import 'package:light_novel_reader_client/utils/design_tokens.dart';
import 'package:light_novel_reader_client/utils/spacing.dart';
import 'package:light_novel_reader_client/utils/text_styles.dart';

/// A reusable empty state component for displaying meaningful messages
/// when there's no content to show.
///
/// Includes an icon, title, description, and optional action button.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    this.icon = Icons.inbox_outlined,
    required this.title,
    this.description,
    this.actionLabel,
    this.onAction,
    this.iconColor,
    this.backgroundColor,
    this.maxWidth = 400,
  });

  final IconData icon;
  final String title;
  final String? description;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Color? iconColor;
  final Color? backgroundColor;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDarkMode(context);

    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Padding(
          padding: Spacing.emptyStatePadding,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: (iconColor ?? Theme.of(context).primaryColor).withValues(alpha: isDark ? 0.15 : 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  size: 40,
                  color: iconColor ?? Theme.of(context).primaryColor.withValues(alpha: isDark ? 0.6 : 0.5),
                ),
              ),
              const SizedBox(height: Spacing.lg),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyles.headlineSmall(context).copyWith(
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: Spacing.sm),
              if (description != null)
                Text(
                  description!,
                  textAlign: TextAlign.center,
                  style: TextStyles.bodyMedium(context).copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: Spacing.lg),
                ElevatedButton.icon(
                  onPressed: onAction,
                  icon: const Icon(Icons.add, size: 18),
                  label: Text(actionLabel!),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: Spacing.lg,
                      vertical: Spacing.md,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: DesignTokens.radiusMedium,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class NoResultsState extends StatelessWidget {
  const NoResultsState({
    super.key,
    this.query,
    this.onClear,
  });

  final String? query;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      icon: Icons.search_off,
      title: 'No Results Found',
      description:
          query != null ? 'No items match "$query". Try a different search term.' : 'No items match your current filters.',
      actionLabel: onClear != null ? 'Clear Filters' : null,
      onAction: onClear,
    );
  }
}

class NothingHereState extends StatelessWidget {
  const NothingHereState({
    super.key,
    this.actionLabel,
    this.onAction,
  });

  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      icon: Icons.folder_open_outlined,
      title: 'Nothing Here Yet',
      description: 'Start adding items to see them here.',
      actionLabel: actionLabel,
      onAction: onAction,
    );
  }
}
