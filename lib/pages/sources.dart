import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:light_novel_reader_client/components/empty_state.dart';
import 'package:light_novel_reader_client/extensions/context_extensions.dart';
import 'package:light_novel_reader_client/globals.dart';
import 'package:light_novel_reader_client/utils/design_tokens.dart';
import 'package:light_novel_reader_client/utils/spacing.dart';
import 'package:light_novel_reader_client/utils/text_styles.dart';

class SourcesPage extends StatelessWidget {
  const SourcesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
      appBar: AppBar(
        scrolledUnderElevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Sources', style: TextStyles.titleLarge(context)),
            Text('${apiController.sources.length} available',
                style: TextStyles.labelMedium(context).copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                )),
          ],
        ),
        actions: [
          Tooltip(
            message: 'Global Search',
            child: IconButton(
              icon: const Icon(Icons.search),
              onPressed: () async {
                uiController.searchPage = 'globalSearch';
              },
            ),
          ),
          if (context.isTabletOrDesktop)
            Tooltip(
              message: 'Refresh Sources',
              child: IconButton(
                icon: const Icon(Icons.refresh_rounded),
                onPressed: () async {
                  await apiController.fetchSources();
                },
              ),
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await apiController.fetchSources();
        },
        child: Obx(() {
          if (apiController.isLoading) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (apiController.sources.isEmpty) {
            return const EmptyState(
              icon: Icons.storage_outlined,
              title: 'No Sources Available',
              description: 'Unable to load sources. Check your connection.',
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(Spacing.md),
            itemCount: apiController.sources.length,
            itemBuilder: (context, index) {
              final source = apiController.sources[index];
              final icon = '${client.baseUrl}/proxy/icon?source=${source.name}';

              return Container(
                margin: const EdgeInsets.only(bottom: Spacing.sm),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  borderRadius: DesignTokens.radiusLarge,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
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
                      apiController.setSource(source.name);
                      apiController.fetchLatest(source: source.name);
                      uiController.searchPage = 'search';
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(Spacing.md),
                      child: Row(
                        children: [
                          // Source icon
                          Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              borderRadius: DesignTokens.radiusMedium,
                              color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                            ),
                            child: ClipRRect(
                              borderRadius: DesignTokens.radiusMedium,
                              child: Image.network(
                                icon,
                                height: 48,
                                width: 48,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) => Icon(
                                  Icons.book_online_rounded,
                                  size: 28,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: Spacing.md),

                          // Source name
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  source.name,
                                  style: TextStyles.bodyLarge(context).copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                if (source.hasFilters) ...[
                                  const SizedBox(height: Spacing.xxs),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: Spacing.xs,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(DesignTokens.radiusXs),
                                    ),
                                    child: Text(
                                      '${source.filters.length} filters',
                                      style: TextStyles.labelSmall(context).copyWith(
                                        color: Theme.of(context).colorScheme.primary,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),

                          // Arrow indicator
                          Icon(
                            Icons.arrow_forward_ios_rounded,
                            size: 16,
                            color: Theme.of(context).colorScheme.onSurfaceVariant.withOpacity(0.5),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          );
        }),
      ),
    );
  }
}
