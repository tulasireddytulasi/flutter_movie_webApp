import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:moviewebapp/app/core/responses/api_constants.dart';

class MoviesCard extends StatefulWidget {
  const MoviesCard({
    super.key,
    required this.poster,
    required this.movieName,
    required this.movieId,
    required this.voidCallback,
    this.fillWidth = false,
  });

  final String poster;
  final String movieName;
  final String movieId;
  final VoidCallback voidCallback;
  final bool fillWidth;

  static const double aspectRatio = 5 / 7;

  static double heightFor(BuildContext context) => widthFor(context) / aspectRatio;

  static double widthFor(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final bool isMobileOS =
        defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS;
    final double screenWidth = isMobileOS ? size.shortestSide : size.width;
    final double visibleCards = screenWidth < 600
        ? 3.25
        : screenWidth < 1024
        ? 4.3
        : screenWidth < 1440
        ? 5.3
        : 6.3;
    return ((screenWidth - 32) / visibleCards).clamp(100.0, 240.0).toDouble();
  }

  @override
  State<MoviesCard> createState() => _MoviesCardState();
}

class _MoviesCardState extends State<MoviesCard> with SingleTickerProviderStateMixin {
  late final AnimationController _press;
  late final Animation<double> _scale;
  final _interaction = ValueNotifier<({bool hovered, bool focused})>((hovered: false, focused: false));
  bool _opening = false;

  @override
  void initState() {
    super.initState();
    _press = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 90),
      reverseDuration: const Duration(milliseconds: 260),
    );
    _scale = Tween<double>(
      begin: 1,
      end: .94,
    ).animate(CurvedAnimation(parent: _press, curve: Curves.easeOutCubic, reverseCurve: Curves.easeOutBack));
  }

  bool get _reduceMotion => MediaQuery.of(context).disableAnimations;

  void _down() {
    if (!_opening && !_reduceMotion) _press.forward();
  }

  void _cancel() {
    if (!_opening) _press.reverse();
  }

  Future<void> _open() async {
    if (_opening) return;
    _opening = true;
    if (!_reduceMotion) {
      await _press.forward();
      if (!mounted) return;
      await _press.reverse();
      if (!mounted) return;
    }
    widget.voidCallback();
    if (mounted) _opening = false;
  }

  @override
  void dispose() {
    _press.dispose();
    _interaction.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: _interaction,
    builder: (context, interaction, child) => _buildCard(context, interaction.hovered || interaction.focused),
  );

  Widget _buildCard(BuildContext context, bool highlighted) {
    final theme = Theme.of(context);
    final placeholder = ColoredBox(
      color: theme.colorScheme.surfaceContainerHighest,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.local_movies_outlined, size: 28),
              const SizedBox(height: 8),
              Text(
                widget.movieName,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: theme.textTheme.labelSmall,
              ),
            ],
          ),
        ),
      ),
    );
    return SizedBox(
      width: widget.fillWidth ? double.infinity : MoviesCard.widthFor(context),
      child: Center(
        child: Tooltip(
          message: widget.movieName,
          child: Semantics(
            label: widget.movieName,
            button: true,
            child: ScaleTransition(
              scale: _scale,
              child: AnimatedScale(
                scale: (highlighted) && !_reduceMotion ? 1.025 : 1,
                duration: _reduceMotion ? Duration.zero : const Duration(milliseconds: 160),
                child: AnimatedContainer(
                  duration: _reduceMotion ? Duration.zero : const Duration(milliseconds: 160),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: highlighted ? theme.colorScheme.primary : Colors.transparent, width: 2),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: Material(
                      color: theme.colorScheme.surfaceContainerHighest,
                      child: InkWell(
                        onTap: _open,
                        onTapDown: (_) => _down(),
                        onTapCancel: _cancel,
                        onHover: (value) => _interaction.value = (hovered: value, focused: _interaction.value.focused),
                        onFocusChange: (value) =>
                            _interaction.value = (hovered: _interaction.value.hovered, focused: value),
                        child: ExcludeSemantics(
                          child: AspectRatio(
                            aspectRatio: MoviesCard.aspectRatio,
                            child: widget.poster.startsWith('/') && !widget.poster.startsWith('//')
                                ? Image.network(
                                    ApiConstants.movieImageBaseUrlw500 + widget.poster,
                                    fit: BoxFit.cover,
                                    loadingBuilder: (_, child, progress) => progress == null ? child : placeholder,
                                    errorBuilder: (_, __, ___) => placeholder,
                                  )
                                : placeholder,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
