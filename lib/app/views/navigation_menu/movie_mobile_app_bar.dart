import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:moviewebapp/app/core/utils/assets_path.dart';
import 'package:moviewebapp/app/views/navigation_menu/movie_account_button.dart';
import 'package:moviewebapp/app/views/navigation_menu/widgets/monochrome_toggle.dart';

class MovieMobileAppBar extends StatelessWidget implements PreferredSizeWidget {
  const MovieMobileAppBar({super.key, required this.title, required this.onSearch, this.onLogoTap});

  final String title;
  final VoidCallback onSearch;
  final VoidCallback? onLogoTap;

  @override
  Size get preferredSize => const Size.fromHeight(56);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final iconColor = theme.colorScheme.onSurface;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
      child: Material(
        color: theme.appBarTheme.backgroundColor ?? theme.colorScheme.surface,
        child: SafeArea(
          bottom: false,
          child: SizedBox(
            height: preferredSize.height,
            child: Padding(
              padding: const EdgeInsets.only(left: 12, right: 4),
              child: Row(
                children: [
                  InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: onLogoTap,
                    child: Padding(padding: const EdgeInsets.all(2), child: Image.asset(movieIcon, height: 32)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      layoutBuilder: (current, previous) =>
                          Stack(alignment: Alignment.centerLeft, children: [...previous, if (current != null) current]),
                      child: Text(
                        title.toUpperCase(),
                        key: ValueKey(title),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 15,
                          letterSpacing: 3,
                          color: iconColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  MonochromeToggle(showLabel: false, color: iconColor),
                  IconButton(
                    tooltip: 'Search',
                    onPressed: onSearch,
                    icon: Icon(Icons.search_rounded, color: iconColor),
                  ),
                  IconButton(
                    tooltip: 'Notifications',
                    onPressed: () {},
                    icon: Icon(Icons.notifications_none_rounded, color: iconColor),
                  ),
                  const MovieAccountButton(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
