import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:moviewebapp/app/core/repository/json_objects/x_post_json.dart';
import 'package:moviewebapp/app/models/post_model.dart';
import 'package:moviewebapp/app/views/celeb_preview_screen/celeb_preview_screen.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

enum SpotlightFilter {
  all('All'),
  photoshoots('Photoshoots'),
  behindTheScenes('Behind the Scenes'),
  saved('Saved');

  const SpotlightFilter(this.label);
  final String label;
}

class SpotlightController extends ChangeNotifier {
  SpotlightController(Iterable<PostModel> posts)
    : _posts = List.unmodifiable(posts);

  final List<PostModel> _posts;
  final Set<String> _savedIds = {};
  SpotlightFilter _filter = SpotlightFilter.all;

  SpotlightFilter get filter => _filter;
  bool isSaved(String id) => _savedIds.contains(id);

  static SpotlightFilter categoryFor(PostModel post) {
    final content = post.content.toLowerCase();
    return content.contains('#bts') ||
            content.contains('behind the scenes') ||
            content.contains('on set')
        ? SpotlightFilter.behindTheScenes
        : SpotlightFilter.photoshoots;
  }

  List<PostModel> get visiblePosts => _posts
      .where((post) {
        return switch (_filter) {
          SpotlightFilter.all => true,
          SpotlightFilter.saved => isSaved(post.id),
          _ => categoryFor(post) == _filter,
        };
      })
      .toList(growable: false);

  void selectFilter(SpotlightFilter filter) {
    if (_filter == filter) return;
    _filter = filter;
    notifyListeners();
  }

  void toggleSaved(String id) {
    if (!_savedIds.add(id)) _savedIds.remove(id);
    notifyListeners();
  }
}

class SpotlightScreen extends StatelessWidget {
  const SpotlightScreen({super.key, this.posts});

  final List<PostModel>? posts;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => SpotlightController(
        posts ?? XPostJson.marvelMovies.map(PostModel.fromJson),
      ),
      child: const Scaffold(body: SafeArea(child: _SpotlightContent())),
    );
  }
}

class _SpotlightContent extends StatelessWidget {
  const _SpotlightContent();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final horizontalPadding = constraints.maxWidth < 600 ? 16.0 : 32.0;
        final availableWidth = (constraints.maxWidth - horizontalPadding * 2)
            .clamp(0.0, 1160.0);
        final columns = availableWidth >= 1000
            ? 3
            : availableWidth >= 620
            ? 2
            : 1;
        final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
        final cardWidth = (availableWidth - (columns - 1) * 20) / columns;
        final cardHeight =
            cardWidth * 1.25 + 224 * textScale.clamp(1.0, double.infinity);
        final posts = context.watch<SpotlightController>().visiblePosts;
        return CustomScrollView(
          key: const PageStorageKey('spotlight-scroll'),
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                horizontalPadding,
                32,
                horizontalPadding,
                0,
              ),
              sliver: SliverToBoxAdapter(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1160),
                    child: const SpotlightHeader(),
                  ),
                ),
              ),
            ),
            if (posts.isEmpty)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: _SpotlightEmptyState(),
              )
            else
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  horizontalPadding,
                  24,
                  horizontalPadding,
                  40,
                ),
                sliver: SliverLayoutBuilder(
                  builder: (context, constraints) {
                    final inset =
                        ((constraints.crossAxisExtent - availableWidth) / 2)
                            .clamp(0.0, double.infinity);
                    return SliverPadding(
                      padding: EdgeInsets.symmetric(horizontal: inset),
                      sliver: SliverGrid(
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: columns,
                          crossAxisSpacing: 20,
                          mainAxisSpacing: 24,
                          mainAxisExtent: cardHeight,
                        ),
                        delegate: SliverChildBuilderDelegate(
                          (context, index) => SpotlightCard(
                            key: ValueKey(posts[index].id),
                            post: posts[index],
                          ),
                          childCount: posts.length,
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],
        );
      },
    );
  }
}

class SpotlightHeader extends StatelessWidget {
  const SpotlightHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final selected = context.select<SpotlightController, SpotlightFilter>(
      (value) => value.filter,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'THE CINEMA JOURNAL',
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.primary,
            letterSpacing: 3,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Spotlight',
          style: theme.textTheme.headlineLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Fresh frames from the world of cinema.',
          style: theme.textTheme.bodyLarge?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 24),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: SpotlightFilter.values
              .map(
                (filter) => ChoiceChip(
                  label: Text(filter.label),
                  selected: selected == filter,
                  onSelected: (_) =>
                      context.read<SpotlightController>().selectFilter(filter),
                ),
              )
              .toList(),
        ),
      ],
    );
  }
}

class SpotlightCard extends StatelessWidget {
  const SpotlightCard({super.key, required this.post});

  final PostModel post;

  void _openGallery(BuildContext context) {
    Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute(builder: (_) => ImmersivePostDetailScreen(post: post)),
    );
  }

  Future<void> _share(BuildContext context) async {
    final box = context.findRenderObject() as RenderBox?;
    try {
      await SharePlus.instance.share(
        ShareParams(
          title: '${post.name} — Spotlight',
          text:
              '${post.name}\n${post.content}${post.imageUrls.isEmpty ? '' : '\n${post.imageUrls.first}'}',
          sharePositionOrigin: box == null
              ? null
              : box.localToGlobal(Offset.zero) & box.size,
        ),
      );
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to share this post. Please try again.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final saved = context.select<SpotlightController, bool>(
      (value) => value.isSaved(post.id),
    );
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      color: theme.colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: 4 / 5,
            child: InkWell(
              onTap: post.imageUrls.isEmpty
                  ? null
                  : () => _openGallery(context),
              child: Semantics(
                button: post.imageUrls.isNotEmpty,
                label:
                    'Open ${post.name} gallery, ${post.imageUrls.length} photos',
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    SpotlightCover(imageUrl: post.imageUrls.firstOrNull),
                    if (post.imageUrls.isNotEmpty)
                      Positioned(
                        top: 12,
                        right: 12,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.7),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.collections_outlined,
                                  size: 15,
                                  color: Colors.white,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  '1 / ${post.imageUrls.length}',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    SpotlightController.categoryFor(post).label.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.primary,
                      letterSpacing: 1.4,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    post.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    post.content,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const Spacer(),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          post.timestamp,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: saved
                            ? 'Remove from saved'
                            : 'Save for this session',
                        isSelected: saved,
                        selectedIcon: const Icon(Icons.bookmark),
                        icon: const Icon(Icons.bookmark_border),
                        onPressed: () => context
                            .read<SpotlightController>()
                            .toggleSaved(post.id),
                      ),
                      Builder(
                        builder: (buttonContext) => IconButton(
                          tooltip: 'Share post',
                          icon: const Icon(Icons.ios_share_outlined),
                          onPressed: () => _share(buttonContext),
                        ),
                      ),
                    ],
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

class SpotlightCover extends StatefulWidget {
  const SpotlightCover({super.key, required this.imageUrl});

  final String? imageUrl;

  @override
  State<SpotlightCover> createState() => _SpotlightCoverState();
}

class _SpotlightCoverState extends State<SpotlightCover> {
  final ValueNotifier<int> _attempt = ValueNotifier(0);

  @override
  void dispose() {
    _attempt.dispose();
    super.dispose();
  }

  Future<void> _retry() async {
    final url = widget.imageUrl;
    if (url == null) return;
    await CachedNetworkImage.evictFromCache(url);
    if (mounted) _attempt.value++;
  }

  @override
  Widget build(BuildContext context) {
    final placeholder = ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: const Center(child: Icon(Icons.photo_outlined, size: 40)),
    );
    final url = widget.imageUrl;
    if (url == null || url.isEmpty) return placeholder;
    return ValueListenableBuilder<int>(
      valueListenable: _attempt,
      builder: (context, attempt, child) => CachedNetworkImage(
        key: ValueKey('$url-$attempt'),
        imageUrl: url,
        fit: BoxFit.cover,
        placeholder: (_, _) => placeholder,
        errorWidget: (_, _, _) => ColoredBox(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.broken_image_outlined, size: 32),
                const SizedBox(height: 8),
                TextButton(onPressed: _retry, child: const Text('Retry image')),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SpotlightEmptyState extends StatelessWidget {
  const _SpotlightEmptyState();

  @override
  Widget build(BuildContext context) {
    final saved = context.select<SpotlightController, bool>(
      (value) => value.filter == SpotlightFilter.saved,
    );
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              saved ? Icons.bookmarks_outlined : Icons.photo_library_outlined,
              size: 40,
            ),
            const SizedBox(height: 16),
            Text(
              saved ? 'Your collection starts here' : 'No stories here yet',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              saved
                  ? 'Save a story to find it here during this visit.'
                  : 'Try another category for more from the cinema journal.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
