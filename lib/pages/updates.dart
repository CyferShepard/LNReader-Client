import 'package:enhanced_paginated_view/enhanced_paginated_view.dart';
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

class UpdatesPage extends StatelessWidget {
  const UpdatesPage({super.key});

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
              Text('Latest Updates', style: TextStyles.titleLarge(context)),
              Text('${updatesController.itemCount} new chapters',
                  style: TextStyles.labelMedium(context).copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  )),
            ],
          ),
          actions: [
            CustomSearchBar(
              initialValue: updatesController.searchQuery,
              onChanged: (value) {
                updatesController.searchQuery = (value);
              },
              onClear: () {
                updatesController.searchQuery = '';
              },
              hintText: 'Search Latest',
            ),
            if (context.isTabletOrDesktop) ...[
              const SizedBox(width: Spacing.xs),
              Tooltip(
                message: 'Refresh',
                child: IconButton(
                  icon: const Icon(Icons.refresh_rounded),
                  onPressed: () async {
                    await updatesController.getUpdates();
                  },
                ),
              ),
            ],
          ],
        ),
        body: RefreshIndicator(
          onRefresh: () async {
            await updatesController.getUpdates();
          },
          child: Obx(() {
            if (updatesController.isLoading) {
              return const Center(child: CircularProgressIndicator());
            }
            if (updatesController.updates.isEmpty) {
              return const EmptyState(
                icon: Icons.new_releases_outlined,
                title: 'No Updates Yet',
                description: 'Check back later for new chapters from your favourites.',
              );
            }

            final items = updatesController.updates.where((updateItem) {
              final searchQuery = updatesController.searchQuery.toLowerCase();
              return updateItem.title.toLowerCase().contains(searchQuery) ||
                  updateItem.chapter.title.toLowerCase().contains(searchQuery);
            }).toList();

            if (items.isEmpty) {
              return const NoResultsState();
            }

            final Map<String, List<dynamic>> grouped = {};
            final dateFormat = DateFormat('yyyy-MM-dd');
            for (var item in items) {
              final dateKey = dateFormat.format(item.chapter.dateAdded);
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
              child: EnhancedPaginatedView(
                onLoadMore: (page) {
                  updatesController.loadMoreUpdates();
                },
                hasReachedMax: updatesController.currentPage >= updatesController.totalPages,
                itemsPerPage: updatesController.pageSize,
                delegate: EnhancedDelegate(
                  listOfData: displayList,
                  status: EnhancedStatus.loaded,
                ),
                builder: (items, physics, reverse, shrinkWrap) {
                  return ListView.builder(
                    itemCount: items.length,
                    physics: physics,
                    shrinkWrap: shrinkWrap,
                    reverse: reverse,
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
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        );
                      } else {
                        final updateItem = entry['item'];
                        final novelCardData = updateItem;
                        return _UpdateListItem(
                          updateItem: updateItem,
                          novelCardData: novelCardData,
                          placeholderImage: placeholderImage,
                        );
                      }
                    },
                  );
                },
              ),
            );
          }),
        ),
      ),
    );
  }
}

class _UpdateListItem extends StatelessWidget {
  final dynamic updateItem;
  final dynamic novelCardData;
  final DefaultPlaceholderImage placeholderImage;

  const _UpdateListItem({
    required this.updateItem,
    required this.novelCardData,
    required this.placeholderImage,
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
              updateItem.url,
              source: updateItem.source,
              canCacheChapters: true,
              canCacheNovel: true,
              additionalProps: updateItem.additionalProps,
            );
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => DetailsView(
                  source: updateItem.source,
                  canCacheChapters: true,
                  canCacheNovel: true,
                ),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(Spacing.xs),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: DesignTokens.radiusMedium,
                  child: Image.network(
                    height: 140,
                    width: 90,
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
                        'Chapter ${updateItem.chapter.index}',
                        style: TextStyles.bodySmall(context).copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: Spacing.xs),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: Spacing.xs,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.error.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(DesignTokens.radiusXs),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.circle,
                              size: 8,
                              color: Theme.of(context).colorScheme.error,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              DateFormat.jm().format(updateItem.chapter.dateAdded),
                              style: TextStyles.labelMedium(context).copyWith(
                                color: Theme.of(context).colorScheme.error,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
