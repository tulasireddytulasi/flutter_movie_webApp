import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:moviewebapp/app/core/utils/assets_path.dart';
import 'package:moviewebapp/app/views/navigation_menu/movie_account_button.dart';

class MovieAppBar extends StatefulWidget {
  final int selectedIndex;
  final Function(int) onChange;
  final List<String> titles;
  final Color backGroundColor;
  final Future<bool> Function(int)? canChange;
  final VoidCallback? onSearch;
  final int searchIndex;

  const MovieAppBar({
    super.key,
    this.selectedIndex = 0,
    required this.onChange,
    required this.titles,
    required this.backGroundColor,
    this.canChange,
    this.onSearch,
    this.searchIndex = -1,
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

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final searchSelected = widget.selectedIndex == widget.searchIndex;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
      child: Container(
        decoration: BoxDecoration(
          color: widget.backGroundColor,
          border: Border(bottom: BorderSide(color: colorScheme.outlineVariant.withValues(alpha: 0.15))),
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
                    child: Padding(padding: const EdgeInsets.all(4), child: Image.asset(movieIcon, height: 38)),
                  ),
                ),
                const SizedBox(width: 20),
                for (var i = 0; i < widget.titles.length; i++) _navItem(context, i, widget.titles[i]),
                const Spacer(),
                IconButton(
                  tooltip: 'Search',
                  onPressed: widget.onSearch ?? () => _select(widget.searchIndex),
                  style: IconButton.styleFrom(
                    backgroundColor: searchSelected ? colorScheme.primary.withValues(alpha: 0.15) : null,
                  ),
                  icon: SvgPicture.asset(
                    searchIcon,
                    colorFilter: ColorFilter.mode(
                      searchSelected ? colorScheme.primary : colorScheme.onSurfaceVariant,
                      BlendMode.srcIn,
                    ),
                    semanticsLabel: 'A movie search icon',
                    width: 24,
                    height: 24,
                  ),
                ),
                const SizedBox(width: 8),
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
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => _select(index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: selected ? colorScheme.primary.withValues(alpha: 0.15) : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: selected ? colorScheme.primary : colorScheme.onSurfaceVariant,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}
