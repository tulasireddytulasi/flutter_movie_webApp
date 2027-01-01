import 'package:flutter/material.dart';
import 'package:moviewebapp/app/models/popular_actors_model.dart';
import 'package:moviewebapp/app/providers/people_provider.dart';
import 'package:moviewebapp/app/views/all_actors_page/widgets/actor_manifest_card.dart';
import 'package:moviewebapp/app/views/dashboard/widgets/manifest_section_header.dart';
import 'package:provider/provider.dart';

class TopDirectors extends StatefulWidget {
  const TopDirectors({super.key});

  @override
  State<TopDirectors> createState() => _TopDirectorsState();
}

class _TopDirectorsState extends State<TopDirectors> {
  static const _directorLimit = 20;
  static const _cardWidth = 160.0;
  static const _listHeight = 240.0;

  final List<Actors> _directors = [];
  final _loadState =
      ValueNotifier<({bool loading, bool hasError})>((loading: false, hasError: false));

  @override
  void initState() {
    super.initState();
    _loadDirectors();
  }

  Future<void> _loadDirectors() async {
    if (_loadState.value.loading || _directors.isNotEmpty) return;
    _loadState.value = (loading: true, hasError: false);
    try {
      final result = await context
          .read<PeopleProvider>()
          .fetchPopularPeoplePage(department: 'Directing');
      if (!mounted) return;
      _directors.addAll(result.actors.take(_directorLimit));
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
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ManifestSectionHeader(
            title: 'Top Directors',
            count: _directors.length,
          ),
          const SizedBox(height: 18),
          if (_directors.isEmpty && loading)
            _stateBox(CircularProgressIndicator(
              strokeWidth: 1.5,
              color: scheme.onSurface.withValues(alpha: 0.5),
            ))
          else if (_directors.isEmpty && hasError)
            _errorMessage()
          else if (_directors.isEmpty)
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
                itemCount: _directors.length,
                separatorBuilder: (_, __) => const SizedBox(width: 20),
                itemBuilder: (context, index) => SizedBox(
                  width: _cardWidth,
                  child: ActorManifestCard(
                    index: index,
                    actorId: _directors[index].id.toString(),
                    actorName: _directors[index].name ?? '',
                    profilePath: _directors[index].profilePath ?? '',
                    department: _directors[index].knownForDepartment ?? 'Directing',
                    imageAspectRatio: 1,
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
            TextButton(onPressed: _loadDirectors, child: const Text('RETRY')),
          ],
        ),
      );
}
