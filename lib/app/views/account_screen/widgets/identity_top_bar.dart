import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:moviewebapp/app/views/account_screen/widgets/account_style.dart';

/// `◁  IDENTITY FILE ──────── STATUS: ACTIVE`
class IdentityTopBar extends StatelessWidget {
  const IdentityTopBar({super.key, required this.active, this.title = 'IDENTITY FILE'});

  final bool active;
  final String title;

  static const double _compactWidth = 520;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final statusColor = active ? scheme.primary : scheme.onSurface.withValues(alpha: 0.35);
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < _compactWidth;
        final titleText = Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontFamily: kAccountMonoFont,
            fontSize: compact ? 12 : 13,
            letterSpacing: compact ? 2 : 3,
            color: scheme.onSurface,
          ),
        );
        final status = Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 6, height: 6, color: statusColor),
            const SizedBox(width: 6),
            Text(
              compact ? (active ? 'ACTIVE' : 'OFFLINE') : (active ? 'STATUS: ACTIVE' : 'STATUS: OFFLINE'),
              style: TextStyle(fontFamily: kAccountMonoFont, fontSize: 10, letterSpacing: 2, color: statusColor),
            ),
          ],
        );
        return Row(
          children: [
            IconButton(
              tooltip: 'Back',
              onPressed: () => context.canPop() ? context.pop() : context.go('/'),
              icon: Icon(Icons.arrow_back, size: 20, color: scheme.onSurface),
            ),
            const SizedBox(width: 4),
            if (compact)
              Expanded(child: titleText)
            else ...[
              titleText,
              const SizedBox(width: 14),
              Expanded(child: Divider(height: 1, thickness: 1, color: scheme.onSurface.withValues(alpha: 0.15))),
            ],
            const SizedBox(width: 12),
            status,
          ],
        );
      },
    );
  }
}
