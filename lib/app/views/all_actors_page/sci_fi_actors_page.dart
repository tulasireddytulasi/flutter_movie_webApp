import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:infinite_scroll_pagination/infinite_scroll_pagination.dart';
import 'package:moviewebapp/app/models/popular_actors_model.dart';
import 'package:moviewebapp/app/providers/people_provider.dart';
import 'package:moviewebapp/app/views/all_actors_page/widgets/actor_manifest_card.dart';
import 'package:moviewebapp/app/views/all_actors_page/widgets/manifest_header.dart';
import 'package:provider/provider.dart';

/// Sci-fi minimal ("manifest") take on the actors directory.
///
/// State lives in [PeopleProvider] and [PagingController]; the only local
/// state is per-card hover handled with [ValueNotifier].
class SciFiActorsPage extends StatefulWidget {
  const SciFiActorsPage({super.key});

  @override
  State<SciFiActorsPage> createState() => _SciFiActorsPageState();
}

class _SciFiActorsPageState extends State<SciFiActorsPage>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  final PagingController<int, Actors> _pagingController =
      PagingController(firstPageKey: 1);
  final Map<int, String> _cursorByPage = {};
  late final PeopleProvider _peopleProvider;

  @override
  void initState() {
    super.initState();
    _peopleProvider = context.read<PeopleProvider>();
    _pagingController.addPageRequestListener(
      (pageKey) => _fetchPage(pageKey),
    );
  }

  Future<void> _fetchPage(int pageKey) async {
    try {
      final page = await _peopleProvider.fetchPopularPeoplePage(
        cursorAfter: _cursorByPage[pageKey],
      );
      if (!mounted) return;

      final nextCursor = page.nextCursor;
      if (nextCursor == null) {
        _pagingController.appendLastPage(page.actors);
      } else {
        _cursorByPage[pageKey + 1] = nextCursor;
        _pagingController.appendPage(page.actors, pageKey + 1);
      }
    } catch (error, stackTrace) {
      log('SciFiActorsPage._fetchPage error: $error',
          error: error, stackTrace: stackTrace);
      _pagingController.error = error;
    }
  }

  @override
  void dispose() {
    _pagingController.dispose();
    super.dispose();
  }

  int _columnsFor(double width) =>
      (width ~/ 190).clamp(2, 8);

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1400),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 24),
                  ListenableBuilder(
                    listenable: _pagingController,
                    builder: (context, _) => ManifestHeader(
                      title: 'ALL ACTORS',
                      loadedCount:
                          _pagingController.itemList?.length ?? 0,
                    ),
                  ),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        return PagedGridView<int, Actors>(
                          pagingController: _pagingController,
                          showNewPageProgressIndicatorAsGridChild: false,
                          showNewPageErrorIndicatorAsGridChild: false,
                          showNoMoreItemsIndicatorAsGridChild: false,
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount:
                                _columnsFor(constraints.maxWidth),
                            childAspectRatio: 0.58,
                            crossAxisSpacing: 28,
                            mainAxisSpacing: 32,
                          ),
                          builderDelegate:
                              PagedChildBuilderDelegate<Actors>(
                            itemBuilder: (context, actor, index) =>
                                ActorManifestCard(
                              index: index,
                              actorId: actor.id.toString(),
                              actorName: actor.name ?? '',
                              profilePath: actor.profilePath ?? '',
                              department: actor.knownForDepartment,
                              colorOnHover: true,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
