import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:light_novel_reader_client/components/default_placeholder_image.dart';
import 'package:light_novel_reader_client/components/genre_chip.dart';
import 'package:light_novel_reader_client/components/segmented_badge_row.dart';
import 'package:light_novel_reader_client/globals.dart';
import 'package:light_novel_reader_client/themes/app_theme.dart';
import 'package:light_novel_reader_client/utils/design_tokens.dart';
import 'package:light_novel_reader_client/utils/spacing.dart';
import 'package:light_novel_reader_client/utils/text_styles.dart';

class NovelCard extends StatelessWidget {
  const NovelCard({
    super.key,
    required this.novelCardData,
    this.novelCardChapterData,
    this.onTap,
    this.maxWidth = 200,
    this.maxHeight = 410,
    this.imageHeight = 230,
  });

  final NovelCardData novelCardData;
  final NovelCardChapterData? novelCardChapterData;
  final VoidCallback? onTap;
  final double maxWidth;
  final double maxHeight;
  final double imageHeight;

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDarkMode(context);
    final placeholderImage = DefaultPlaceholderImage(
      maxWidth: maxWidth,
      imageHeight: imageHeight,
    );

    final showReadCount = novelCardData.readCount != null && novelCardData.readCount! > 0;
    final readCountMatchesChapterCount = novelCardData.chapterCount != null &&
        novelCardData.readCount != null &&
        novelCardData.readCount! >= novelCardData.chapterCount!;
    final showChapterCount =
        novelCardData.chapterCount != null && !readCountMatchesChapterCount && novelCardData.chapterCount! > 0;

    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth, maxHeight: maxHeight),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: DesignTokens.radiusLarge,
            color: Theme.of(context).colorScheme.surfaceContainer,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.08),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: DesignTokens.radiusLarge,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stack(
                  children: [
                    _buildCoverImage(isDark, placeholderImage),
                    Positioned.fill(
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.transparent,
                              Colors.black.withValues(alpha: 0.3),
                            ],
                            stops: const [0.7, 1.0],
                          ),
                        ),
                      ),
                    ),
                    if (showReadCount || showChapterCount)
                      Positioned(
                        top: Spacing.sm,
                        left: Spacing.sm,
                        child: SegmentedBadgeRow(
                          items: [
                            if (showReadCount)
                              BadgeData(
                                label: '${novelCardData.readCount}',
                                toolTip: 'Read',
                                backgroundColor:
                                    isDark ? const Color(0xFF4CAF50).withValues(alpha: 0.9) : const Color(0xFF66BB6A),
                                textStyle: TextStyles.labelSmall(context).copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            if (showChapterCount)
                              BadgeData(
                                label: '${novelCardData.chapterCount}',
                                toolTip: 'Chapters',
                                backgroundColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.9),
                                textStyle: TextStyles.labelSmall(context).copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.all(Spacing.sm),
                  child: Tooltip(
                    message: novelCardData.title,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          height: (TextStyles.bodyMedium(context).fontSize ?? 14) * 2.2,
                          child: AutoSizeText(
                            novelCardData.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            minFontSize: 11,
                            maxFontSize: 14,
                            style: TextStyles.bodyMedium(context).copyWith(
                              fontWeight: FontWeight.w600,
                              height: 1.3,
                            ),
                          ),
                        ),
                        if (novelCardChapterData != null) ...[
                          const SizedBox(height: Spacing.xs),
                          AutoSizeText(
                            'Chapter ${novelCardChapterData!.index}',
                            style: TextStyles.bodySmall(context).copyWith(
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                          ),
                          if (novelCardChapterData!.date != null) ...[
                            const SizedBox(height: Spacing.xs),
                            AutoSizeText(
                              DateFormat('MMM d, y').format(novelCardChapterData!.date!),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              minFontSize: 9,
                              maxFontSize: 11,
                              style: TextStyles.bodySmall(context).copyWith(
                                color: Theme.of(context).colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ],
                        if (novelCardData.genres.isNotEmpty) ...[
                          const SizedBox(height: Spacing.xs),
                          Wrap(
                            spacing: Spacing.xxs,
                            runSpacing: Spacing.xxs,
                            children: novelCardData.genres.take(2).map((genre) {
                              return GenreChip(
                                genre: genre,
                                textStyle: TextStyles.labelSmall(context).copyWith(
                                  fontWeight: FontWeight.w500,
                                  color: isDark
                                      ? Theme.of(context).colorScheme.onSurfaceVariant.withValues(alpha: 0.7)
                                      : Theme.of(context).colorScheme.onSurfaceVariant,
                                ),
                                decoration: BoxDecoration(
                                  color: Theme.of(context).colorScheme.secondary.withValues(alpha: 0.3),
                                  borderRadius: BorderRadius.circular(DesignTokens.radiusXs),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: Spacing.xs,
                                  vertical: 2,
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCoverImage(bool isDark, Widget placeholderImage) {
    if (novelCardData.cover.isEmpty) return placeholderImage;

    return AspectRatio(
      aspectRatio: maxWidth / imageHeight,
      child: Image.network(
        '${client.baseUrl}/proxy/imageProxy?imageUrl=${novelCardData.cover}&cacheImage=${novelCardData.cacheImage}',
        fit: BoxFit.cover,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return Container(
            color: Theme.of(context).colorScheme.surfaceContainerHigh,
            child: Center(
              child: CircularProgressIndicator(
                value: loadingProgress.expectedTotalBytes != null
                    ? loadingProgress.cumulativeBytesLoaded / loadingProgress.expectedTotalBytes!
                    : null,
                strokeWidth: 2,
                color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.5),
              ),
            ),
          );
        },
        errorBuilder: (context, error, stackTrace) => placeholderImage,
      ),
    );
  }
}

class NovelCardData {
  final String title;
  final String cover;
  final bool cacheImage;
  final String url;
  final String source;
  final int? chapterCount;
  final int? readCount;
  final List<String> genres;

  NovelCardData({
    required this.title,
    required this.cover,
    this.cacheImage = true,
    required this.url,
    required this.source,
    this.chapterCount,
    this.readCount,
    this.genres = const [],
  });
}

class NovelCardChapterData {
  final int index;
  final DateTime? date;

  NovelCardChapterData({
    required this.index,
    this.date,
  });
}
