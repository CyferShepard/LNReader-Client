import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:light_novel_reader_client/components/empty_state.dart';
import 'package:light_novel_reader_client/components/favourites_sort_options.dart';
import 'package:light_novel_reader_client/components/novel_card.dart';
import 'package:light_novel_reader_client/components/search_bar.dart';
import 'package:light_novel_reader_client/extensions/context_extensions.dart';
import 'package:light_novel_reader_client/globals.dart';
import 'package:light_novel_reader_client/models/categories.dart';
import 'package:light_novel_reader_client/pages/details/details_view.dart';
import 'package:light_novel_reader_client/utils/spacing.dart';
import 'package:light_novel_reader_client/utils/text_styles.dart';
import 'package:tab_container/tab_container.dart';

class FavouritesView extends StatelessWidget {
  const FavouritesView({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => Scaffold(
        backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
        appBar: AppBar(
          scrolledUnderElevation: 0,
          title: Text(
            'Favourites',
            style: TextStyles.titleLarge(context),
          ),
          actions: [
            CustomSearchBar(
              initialValue: favouritesController.searchQuery,
              onChanged: (value) {
                favouritesController.searchQuery = (value);
              },
              onClear: () {
                favouritesController.searchQuery = '';
              },
              hintText: 'Search Favourites',
            ),
            const SizedBox(width: Spacing.xs),
            FavouritesSortButton(),
            if (context.isTabletOrDesktop) ...[
              const SizedBox(width: Spacing.xs),
              Tooltip(
                message: 'Refresh',
                child: IconButton(
                  icon: const Icon(Icons.refresh_rounded),
                  onPressed: () async {
                    await favouritesController.getFavourites(
                      getCategories: true,
                    );
                  },
                ),
              ),
            ],
          ],
        ),
        body: RefreshIndicator(
          onRefresh: () async {
            await favouritesController.getFavourites(getCategories: true);
          },
          child: Obx(
            () {
              if (favouritesController.isLoading) {
                return const Center(
                  child: CircularProgressIndicator(),
                );
              }

              if (uiController.categories.isEmpty) {
                uiController.categories = [
                  Categories(name: 'All', username: ''),
                ];
              }

              return TabContainer(
                tabEdge: TabEdge.top,
                tabMaxLength: 150,
                borderRadius: BorderRadius.circular(10),
                tabBorderRadius: BorderRadius.circular(10),
                childPadding: const EdgeInsets.only(top: Spacing.sm),
                selectedTextStyle: const TextStyle(fontSize: 15.0),
                unselectedTextStyle: TextStyle(
                  color: Theme.of(context).colorScheme.surface,
                  fontSize: 13.0,
                ),
                colors: uiController.categories.map((c) => Theme.of(context).colorScheme.surface).toList(),
                tabs: uiController.categories
                    .map((c) => Text(
                          c.name,
                          style: Theme.of(context).textTheme.titleMedium!.copyWith(
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                        ))
                    .toList(),
                children: uiController.categories.map((c) => favouritesBody(context, c.name)).toList(),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget favouritesBody(BuildContext context, String category) {
    return Obx(() {
      final items = favouritesController.favourites.where((novel) {
        final searchQuery = favouritesController.searchQuery.toLowerCase();
        return (novel.title.toLowerCase().contains(searchQuery) || novel.author.toLowerCase().contains(searchQuery)) &&
            (novel.categories.contains(category) || category == 'All');
      }).toList();

      if (items.isEmpty) {
        return ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            SizedBox(
              height: context.height / 1.25,
              child: const EmptyState(
                icon: Icons.favorite_border_rounded,
                title: 'No Favourites Yet',
                description: 'Add novels to your favourites to track them easily.',
              ),
            ),
          ],
        );
      }

      return Padding(
        padding: const EdgeInsets.all(Spacing.md),
        child: GridView.builder(
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 200,
            mainAxisSpacing: Spacing.md,
            crossAxisSpacing: Spacing.md,
            childAspectRatio: 0.625,
          ),
          itemCount: items.length,
          itemBuilder: (context, index) {
            return NovelCard(
              maxHeight: 340,
              novelCardData: NovelCardData(
                title: items[index].title,
                cover: items[index].cover,
                url: items[index].url,
                source: items[index].source,
                chapterCount: items[index].chapterCount,
                readCount: items[index].readCount,
              ),
              onTap: () {
                apiController.fetchDetails(
                  items[index].url,
                  source: items[index].source,
                  canCacheChapters: true,
                  canCacheNovel: true,
                  categories: items[index].categories,
                  additionalProps: items[index].additionalProps,
                );
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => DetailsView(
                      source: items[index].source,
                      canCacheChapters: true,
                      canCacheNovel: true,
                    ),
                  ),
                );
              },
            );
          },
        ),
      );
    });
  }
}
