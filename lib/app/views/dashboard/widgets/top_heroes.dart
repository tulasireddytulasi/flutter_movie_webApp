import 'package:flutter/material.dart';
import 'package:moviewebapp/app/models/popular_actors_model.dart';
import 'package:moviewebapp/app/providers/people_provider.dart';
import 'package:moviewebapp/app/views/all_actors_page/widgets/actor_manifest_card.dart';
import 'package:moviewebapp/app/views/dashboard/widgets/manifest_section_header.dart';
import 'package:provider/provider.dart';

class TopHeroes extends StatefulWidget {
  const TopHeroes({super.key});

  @override
  State<TopHeroes> createState() => _TopHeroesState();
}

class _TopHeroesState extends State<TopHeroes> {
  static const _actorLimit = 20;
  static const _cardWidth = 170.0;
  static const _listHeight = 300.0;

  final List<Actors> _actors = [];
  final _loadState =
      ValueNotifier<({bool loading, bool hasError})>((loading: false, hasError: false));

  @override
  void initState() {
    super.initState();
    _loadActors();
  }

  Future<void> _loadActors() async {
    if (_loadState.value.loading || _actors.isNotEmpty) return;
    _loadState.value = (loading: true, hasError: false);
    try {
      final result = await context
          .read<PeopleProvider>()
          .fetchPopularPeoplePage(department: 'Acting');
      if (!mounted) return;
      _actors.addAll(result.actors.take(_actorLimit));
      _loadState.value = (loading: false, hasError: false);
    } catch (error) {
      if (!mounted) return;
      _loadState.value = (loading: false, hasError: true);
    }
  }

  @override
  void dispose() {
    _loadState.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
        valueListenable: _loadState,
        builder: (context, loadState, child) => _buildContent(
          context,
          loading: loadState.loading,
          hasError: loadState.hasError,
        ),
      );

  Widget _buildContent(
    BuildContext context, {
    required bool loading,
    required bool hasError,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 24, 18, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ManifestSectionHeader(
            title: 'Top Hollywood Actors',
            count: _actors.length,
          ),
          const SizedBox(height: 18),
          if (_actors.isEmpty && loading)
            _stateBox(CircularProgressIndicator(
              strokeWidth: 1.5,
              color: scheme.onSurface.withValues(alpha: 0.5),
            ))
          else if (_actors.isEmpty && hasError)
            _errorMessage()
          else if (_actors.isEmpty)
            _stateBox(Text(
              'NO ENTRIES FOUND',
              style: TextStyle(
                fontFamily: 'monospace',
                fontSize: 11,
                letterSpacing: 2,
                color: scheme.onSurface.withValues(alpha: 0.4),
              ),
            ))
          else
            SizedBox(
              height: _listHeight,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                itemCount: _actors.length,
                separatorBuilder: (_, __) => const SizedBox(width: 20),
                itemBuilder: (context, index) => SizedBox(
                  width: _cardWidth,
                  child: ActorManifestCard(
                    index: index,
                    actorId: _actors[index].id.toString(),
                    actorName: _actors[index].name ?? '',
                    profilePath: _actors[index].profilePath ?? '',
                    department: _actors[index].knownForDepartment ?? 'Acting',
                    colorOnHover: true,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _stateBox(Widget child) =>
      SizedBox(height: _listHeight, child: Center(child: child));

  Widget _errorMessage() => _stateBox(
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'UNABLE TO LOAD ENTRIES',
              style: TextStyle(
                fontFamily: 'monospace',
                fontSize: 11,
                letterSpacing: 2,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            TextButton(onPressed: _loadActors, child: const Text('RETRY')),
          ],
        ),
      );
}
