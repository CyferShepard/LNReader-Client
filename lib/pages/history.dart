import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:light_novel_reader_client/components/default_placeholder_image.dart';
import 'package:light_novel_reader_client/components/empty_state.dart';
import 'package:light_novel_reader_client/components/search_bar.dart';
import 'package:light_novel_reader_client/extensions/context_extensions.dart';
import 'package:light_novel_reader_client/globals.dart';
import 'package:light_novel_reader_client/pages/details/details_view.dart';
import 'package:light_novel_reader_client/utils/design_tokens.dart';
import 'package:light_novel_reader_client/utils/spacing.dart';
import 'package:light_novel_reader_client/utils/text_styles.dart';

class History extends StatelessWidget {
  const History({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => Scaffold(
        backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
        appBar: AppBar(
          scrolledUnderElevation: 0,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('History', style: TextStyles.titleLarge(context)),
              Text('${historyController.history.length} items',
                  style: TextStyles.labelMedium(context).copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  )),
            ],
          ),
          actions: [
            CustomSearchBar(
              initialValue: historyController.searchQuery,
              onChanged: (value) {
                historyController.searchQuery = (value);
              },
              onClear: () {
                historyController.searchQuery = '';
              },
              hintText: 'Search History',
            ),
            if (context.isTabletOrDesktop) ...[
              const SizedBox(width: Spacing.xs),
              Tooltip(
                message: 'Refresh',
                child: IconButton(
                  icon: const Icon(Icons.refresh_rounded),
                  onPressed: () async {
                    await historyController.getHistory();
                  },
                ),
              ),
            ],
          ],
        ),
        body: RefreshIndicator(
          onRefresh: () async {
            await historyController.getHistory();
          },
          child: Obx(() {
            if (historyController.isLoading) {
              return const Center(child: CircularProgressIndicator());
            }

            final items = historyController.history.where((historyItem) {
              final searchQuery = historyController.searchQuery.toLowerCase();
              return historyItem.chapter.title.toLowerCase().contains(searchQuery) && historyItem.novel != null;
            }).toList();

            if (items.isEmpty) {
              return const EmptyState(
                icon: Icons.history_toggle_off_rounded,
                title: 'No History Yet',
                description: 'Start reading novels to track your progress.',
              );
            }

            final Map<String, List<dynamic>> grouped = {};
            final dateFormat = DateFormat('yyyy-MM-dd');
            for (var item in items) {
              final dateKey = dateFormat.format(item.lastRead);
              grouped.putIfAbsent(dateKey, () => []).add(item);
            }
            final sortedKeys = grouped.keys.toList()..sort((a, b) => b.compareTo(a));

            final List<Map<String, dynamic>> displayList = [];
            for (final key in sortedKeys) {
              displayList.add({'isHeader': true, 'date': key});
              for (final item in grouped[key]!) {
                displayList.add({'isHeader': false, 'item': item});
              }
            }

            const placeholderImage = DefaultPlaceholderImage();

            return Padding(
              padding: const EdgeInsets.all(Spacing.md),
              child: ListView.builder(
                itemCount: displayList.length,
                itemBuilder: (context, index) {
                  final entry = displayList[index];
                  if (entry['isHeader'] == true) {
                    return Padding(
                      padding: const EdgeInsets.only(top: Spacing.lg, bottom: Spacing.sm),
                      child: Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: Theme.of(context).colorScheme.error,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: Spacing.sm),
                          Text(
                            DateFormat.yMMMMd().format(DateTime.parse(entry['date'])),
                            style: TextStyles.titleSmall(context).copyWith(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ],
                      ),
                    );
                  } else {
                    final historyItem = entry['item'];
                    final novelCardData = historyItem.novel;
                    return _HistoryListItem(
                      historyItem: historyItem,
                      novelCardData: novelCardData,
                      placeholderImage: placeholderImage,
                      onDelete: () {
                        historyController.removeFromHistory(historyItem.chapter.url, historyItem.source);
                      },
                    );
                  }
                },
              ),
            );
          }),
        ),
      ),
    );
  }
}

class _HistoryListItem extends StatelessWidget {
  final dynamic historyItem;
  final dynamic novelCardData;
  final DefaultPlaceholderImage placeholderImage;
  final VoidCallback onDelete;

  const _HistoryListItem({
    required this.historyItem,
    required this.novelCardData,
    required this.placeholderImage,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: Spacing.sm),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: DesignTokens.radiusLarge,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: DesignTokens.radiusLarge,
          onTap: () {
            apiController.fetchDetails(
              historyItem.novel.url,
              source: historyItem.source,
              canCacheChapters: true,
              canCacheNovel: true,
              additionalProps: historyItem.novel.additionalProps,
            );
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => DetailsView(
                  source: historyItem.source,
                  canCacheChapters: true,
                  canCacheNovel: true,
                ),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(Spacing.md),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: DesignTokens.radiusMedium,
                  child: Image.network(
                    height: 100,
                    width: 70,
                    '${client.baseUrl}/proxy/imageProxy?imageUrl=${novelCardData.cover}',
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => placeholderImage,
                  ),
                ),
                const SizedBox(width: Spacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        novelCardData.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyles.bodyMedium(context).copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: Spacing.xxs),
                      Text(
                        'Chapter ${historyItem.chapter.index}',
                        style: TextStyles.bodySmall(context).copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: Spacing.xs),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(DesignTokens.radiusXs),
                        child: LinearProgressIndicator(
                          value: historyItem.position ?? 0,
                          minHeight: 4,
                          backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
                          valueColor: AlwaysStoppedAnimation<Color>(
                            Theme.of(context).colorScheme.primary.withValues(alpha: 0.6),
                          ),
                        ),
                      ),
                      const SizedBox(height: Spacing.xxs),
                      Row(
                        children: [
                          Text(
                            '${((historyItem.position ?? 0) * 100).toStringAsFixed(0)}%',
                            style: TextStyles.labelSmall(context).copyWith(
                              color: Theme.of(context).colorScheme.primary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(width: Spacing.sm),
                          Text(
                            '|',
                            style: TextStyles.labelSmall(context).copyWith(
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(width: Spacing.sm),
                          Text(
                            DateFormat('h:mm a').format(historyItem.lastRead),
                            style: TextStyles.labelSmall(context).copyWith(
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    size: 20,
                    color: Theme.of(context).colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
                  ),
                  onPressed: onDelete,
                  padding: const EdgeInsets.all(Spacing.xs),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
