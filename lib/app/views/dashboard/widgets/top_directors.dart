import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:moviewebapp/app/core/responses/api_constants.dart';
import 'package:moviewebapp/app/core/routing/app_router.dart';
import 'package:moviewebapp/app/models/popular_actors_model.dart';
import 'package:moviewebapp/app/providers/people_provider.dart';
import 'package:provider/provider.dart';

class TopDirectors extends StatefulWidget {
  const TopDirectors({super.key});

  @override
  State<TopDirectors> createState() => _TopDirectorsState();
}

class _TopDirectorsState extends State<TopDirectors> {
  static const _pageSize = 4;
  static const _directorLimit = 20;
  static const _maxDiameter = 200.0;
  static const _nameGap = 8.0;
  static const _nameStyle = TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600, height: 1.3);
  final _pageController = PageController();
  final List<Actors> _directors = [];
  final _loadState = ValueNotifier<({bool loading, bool hasError})>((loading: false, hasError: false));
  final _currentPage = ValueNotifier<int>(0);

  @override
  void initState() {
    super.initState();
    _loadDirectors();
  }

  Future<void> _loadDirectors() async {
    if (_loadState.value.loading || _directors.isNotEmpty) return;
    _loadState.value = (loading: true, hasError: false);
    try {
      final result = await context.read<PeopleProvider>().fetchPopularPeoplePage(department: 'Directing');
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
    _pageController.dispose();
    _loadState.dispose();
    _currentPage.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: _loadState,
    builder: (context, loadState, child) =>
        _buildContent(context, loading: loadState.loading, hasError: loadState.hasError),
  );

  Widget _buildContent(BuildContext context, {required bool loading, required bool hasError}) {
    const accent = Color(0xFFE32636);
    final pageCount = (_directors.length / _pageSize).ceil();
    return Container(
      color: const Color(0xFF10090A),
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 4,
                margin: const EdgeInsets.only(right: 12),
                decoration: BoxDecoration(color: accent, borderRadius: BorderRadius.circular(4)),
              ),
              Expanded(
                child: Text(
                  'Top Directors',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          if (_directors.isEmpty && loading)
            const SizedBox(
              height: 180,
              child: Center(child: CircularProgressIndicator(color: accent)),
            )
          else if (_directors.isEmpty && hasError)
            Center(
              child: Column(
                children: [
                  const Text('Unable to load directors.', style: TextStyle(color: Colors.white)),
                  TextButton(onPressed: _loadDirectors, child: const Text('Retry')),
                ],
              ),
            )
          else if (_directors.isEmpty)
            const SizedBox(
              height: 100,
              child: Center(
                child: Text('No directors found.', style: TextStyle(color: Colors.white70)),
              ),
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth < 600 ? 2 : 4;
                final cellWidth = (constraints.maxWidth - 10 - (columns - 1) * 10) / columns;
                final diameter = math.min(cellWidth, _maxDiameter);
                final nameHeight =
                    (MediaQuery.textScalerOf(context).scale(_nameStyle.fontSize!) * _nameStyle.height! * 2)
                        .ceilToDouble();
                final tileHeight = diameter + _nameGap + nameHeight;
                final rows = columns == 2 ? 2 : 1;
                return SizedBox(
                  height: rows * tileHeight + (rows - 1) * 10,
                  child: PageView.builder(
                    controller: _pageController,
                    itemCount: pageCount,
                    onPageChanged: (page) => _currentPage.value = page,
                    itemBuilder: (context, page) {
                      final start = page * _pageSize;
                      final end = math.min(start + _pageSize, _directors.length);
                      return GridView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 5),
                        primary: false,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: columns,
                          crossAxisSpacing: 10,
                          mainAxisSpacing: 10,
                          mainAxisExtent: tileHeight,
                        ),
                        itemCount: end - start,
                        itemBuilder: (context, index) => _DirectorTile(
                          director: _directors[start + index],
                          diameter: diameter,
                          nameStyle: _nameStyle,
                          nameGap: _nameGap,
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          if (pageCount > 1)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: ValueListenableBuilder<int>(
                valueListenable: _currentPage,
                builder: (context, currentPage, child) => Row(
                  children: [
                    for (int page = 0; page < pageCount; page++)
                      Container(
                        width: 24,
                        height: 4,
                        margin: const EdgeInsets.only(right: 6),
                        decoration: BoxDecoration(
                          color: page == currentPage ? accent : const Color(0xFF574044),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    const Spacer(),
                    IconButton(
                      tooltip: 'Previous directors',
                      onPressed: currentPage > 0
                          ? () => _pageController.previousPage(
                              duration: const Duration(milliseconds: 300),
                              curve: Curves.easeOut,
                            )
                          : null,
                      color: Colors.white,
                      disabledColor: Colors.white24,
                      icon: const Icon(Icons.arrow_back),
                    ),
                    IconButton(
                      tooltip: 'Next directors',
                      onPressed: currentPage < pageCount - 1
                          ? () => _pageController.nextPage(
                              duration: const Duration(milliseconds: 300),
                              curve: Curves.easeOut,
                            )
                          : null,
                      color: Colors.white,
                      disabledColor: Colors.white24,
                      icon: const Icon(Icons.arrow_forward),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _DirectorTile extends StatelessWidget {
  const _DirectorTile({required this.director, required this.diameter, required this.nameStyle, required this.nameGap});

  final Actors director;
  final double diameter;
  final TextStyle nameStyle;
  final double nameGap;

  @override
  Widget build(BuildContext context) {
    final name = director.name ?? 'Unknown director';
    final path = director.profilePath;
    const placeholder = Center(child: Icon(Icons.person, color: Color(0xFF86565B), size: 48));
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: director.id == null
            ? null
            : () => context.push(
                '/people/${buildSeoSlug(director.id.toString(), name)}',
                extra: const {detailPresentationExtra: detailPresentationModal},
              ),
        child: Column(
          children: [
            Container(
              width: diameter,
              height: diameter,
              clipBehavior: Clip.antiAlias,
              decoration: const BoxDecoration(color: Color(0xFF211013), shape: BoxShape.circle),
              foregroundDecoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFF86565B), width: 0.3),
              ),
              child: path != null && path.isNotEmpty
                  ? Image.network(
                      '${ApiConstants.movieImageBaseUrlw3422}$path',
                      fit: BoxFit.cover,
                      alignment: Alignment.topCenter,
                      errorBuilder: (_, __, ___) => placeholder,
                    )
                  : placeholder,
            ),
            SizedBox(height: nameGap),
            Text(name, maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: nameStyle),
          ],
        ),
      ),
    );
  }
}
