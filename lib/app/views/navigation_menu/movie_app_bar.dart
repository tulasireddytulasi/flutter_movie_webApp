import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:moviewebapp/app/core/utils/assets_path.dart';
import 'package:moviewebapp/app/views/navigation_menu/movie_account_button.dart';
import 'package:moviewebapp/app/views/navigation_menu/widgets/monochrome_toggle.dart';

class MovieAppBar extends StatefulWidget {
  final int selectedIndex;
  final Function(int) onChange;
  final List<String> titles;
  final Color backGroundColor;
  final Future<bool> Function(int)? canChange;
  final VoidCallback? onSearch;
  final int searchIndex;
  final bool transparent;

  const MovieAppBar({
    super.key,
    this.selectedIndex = 0,
    required this.onChange,
    required this.titles,
    required this.backGroundColor,
    this.canChange,
    this.onSearch,
    this.searchIndex = -1,
    this.transparent = false,
  });

  @override
  State<MovieAppBar> createState() => _MovieAppBarState();
}

class _MovieAppBarState extends State<MovieAppBar> {
  bool _changing = false;

  Future<void> _select(int index) async {
    if (_changing || index == widget.selectedIndex) return;
    _changing = true;
    try {
      final guard = widget.canChange;
      if (guard != null && !await guard(index)) return;
      if (!mounted) return;
      widget.onChange(index);
    } finally {
      _changing = false;
    }
  }

  Color get _idleColor =>
      widget.transparent ? Colors.white.withValues(alpha: 0.95) : Theme.of(context).colorScheme.onSurfaceVariant;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final searchSelected = widget.selectedIndex == widget.searchIndex;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          color: widget.transparent ? Colors.transparent : widget.backGroundColor,
          gradient: widget.transparent
              ? LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.92),
                    Colors.black.withValues(alpha: 0.82),
                    Colors.black.withValues(alpha: 0.72),
                  ],
                  stops: const [0.0, 0.75, 1.0],
                )
              : null,
          boxShadow: widget.transparent
              ? [BoxShadow(color: Colors.black.withValues(alpha: 0.3), blurRadius: 12, offset: const Offset(0, 4))]
              : null,
          border: Border(
            bottom: BorderSide(
              color: widget.transparent
                  ? Colors.white.withValues(alpha: 0.15)
                  : colorScheme.outlineVariant.withValues(alpha: 0.15),
            ),
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Tooltip(
                  message: 'Home',
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => _select(0),
                    child: Padding(padding: const EdgeInsets.all(4), child: Image.asset(movieIcon, height: 34)),
                  ),
                ),
                const SizedBox(width: 10),
                if (MediaQuery.sizeOf(context).width >= 1250) Text(
                  'THE FRIDAY MOVIES',
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 12,
                    letterSpacing: 4,
                    color: _idleColor,
                  ),
                ),
                const SizedBox(width: 28),
                for (var i = 0; i < widget.titles.length; i++) _navItem(context, i, widget.titles[i]),
                const Spacer(),
                MonochromeToggle(color: _idleColor),
                IconButton(
                  tooltip: 'SRCH',
                  onPressed: widget.onSearch ?? () => _select(widget.searchIndex),
                  style: IconButton.styleFrom(
                    backgroundColor: searchSelected ? colorScheme.primary.withValues(alpha: 0.15) : null,
                  ),
                  icon: SvgPicture.asset(
                    searchIcon,
                    colorFilter: ColorFilter.mode(searchSelected ? colorScheme.primary : _idleColor, BlendMode.srcIn),
                    semanticsLabel: 'A movie search icon',
                    width: 24,
                    height: 24,
                  ),
                ),
                IconButton(
                  tooltip: 'ALRT',
                  onPressed: () {},
                  icon: Icon(Icons.notifications_none_rounded, color: _idleColor),
                ),
                const SizedBox(width: 4),
                const MovieAccountButton(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _navItem(BuildContext context, int index, String title) {
    final colorScheme = Theme.of(context).colorScheme;
    final selected = index == widget.selectedIndex;
    final itemColor =
        selected ? colorScheme.onSurface : _idleColor.withValues(alpha: 0.7);
    return Padding(
      padding: const EdgeInsets.only(right: 4),
      child: InkWell(
        onTap: () => _select(index),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                width: 1,
                color: selected ? colorScheme.primary : Colors.transparent,
              ),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '0${index + 1}',
                style: TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                  letterSpacing: 1,
                  color: selected
                      ? colorScheme.primary
                      : itemColor.withValues(alpha: 0.4),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                title.toUpperCase(),
                style: TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 12,
                  letterSpacing: 2,
                  color: itemColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
