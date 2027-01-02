import 'package:flutter/material.dart';
import 'package:moviewebapp/app/bloc/settings/settings_bloc.dart';
import 'package:moviewebapp/app/views/account_screen/widgets/account_style.dart';
import 'package:provider/provider.dart';

/// Inline `MEMORY FEED LAYOUT` section: two preview cards side by side in the
/// account list (Android display-mode pattern), label + radio dot under each.
class FeedLayoutRow extends StatelessWidget {
  const FeedLayoutRow({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final selected = context.select<SettingsBloc, FeedLayout>((bloc) => bloc.state.feedLayout);
    final bloc = context.read<SettingsBloc>();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 14),
          child: Text(
            'MEMORY FEED LAYOUT',
            style: TextStyle(
              fontFamily: kAccountMonoFont,
              fontSize: 12,
              letterSpacing: 2.5,
              color: scheme.onSurface.withValues(alpha: 0.9),
            ),
          ),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _LayoutCard(
                layout: FeedLayout.timeline,
                title: 'TIMELINE',
                selected: selected == FeedLayout.timeline,
                onTap: () => bloc.add(const FeedLayoutChanged(FeedLayout.timeline)),
              ),
            ),
            const SizedBox(width: 18),
            Expanded(
              child: _LayoutCard(
                layout: FeedLayout.archive,
                title: 'ARCHIVE',
                selected: selected == FeedLayout.archive,
                onTap: () => bloc.add(const FeedLayoutChanged(FeedLayout.archive)),
              ),
            ),
          ],
        ),
        Container(
          height: 24,
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: scheme.onSurface.withValues(alpha: 0.08))),
          ),
        ),
      ],
    );
  }
}

/// One selectable layout card: a miniature screen schematic, the layout name,
/// and a radio dot — the Android display-mode pattern in the app's voice.
class _LayoutCard extends StatelessWidget {
  const _LayoutCard({
    required this.layout,
    required this.title,
    required this.selected,
    required this.onTap,
  });

  final FeedLayout layout;
  final String title;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return InkWell(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 110,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: selected ? scheme.primary : scheme.onSurface.withValues(alpha: 0.15),
                  width: selected ? 1.6 : 1,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: _LayoutSchematic(layout: layout, active: selected),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            title,
            style: TextStyle(
              fontFamily: kAccountMonoFont,
              fontSize: 11,
              letterSpacing: 2.5,
              fontWeight: FontWeight.w600,
              color: selected ? scheme.primary : scheme.onSurface.withValues(alpha: 0.6),
            ),
          ),
          const SizedBox(height: 5),
          Container(
            width: 13,
            height: 13,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: selected ? scheme.primary : scheme.onSurface.withValues(alpha: 0.4),
                width: 1.4,
              ),
            ),
            child: selected
                ? Center(
                    child: Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(shape: BoxShape.circle, color: scheme.primary),
                    ),
                  )
                : null,
          ),
        ],
      ),
    );
  }
}

/// Miniature feed schematic drawn inside each preview card.
class _LayoutSchematic extends StatelessWidget {
  const _LayoutSchematic({required this.layout, required this.active});

  final FeedLayout layout;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ink = (active ? scheme.primary : scheme.onSurface).withValues(alpha: 0.75);
    final dim = (active ? scheme.primary : scheme.onSurface).withValues(alpha: 0.3);
    final image = (active ? scheme.primary : scheme.onSurface).withValues(alpha: 0.18);

    Widget bar(double w, {double h = 2.5}) => Container(
          width: w,
          height: h,
          decoration: BoxDecoration(color: dim, borderRadius: BorderRadius.circular(h / 2)),
        );

    // Social post: avatar + name line, image block, action ticks.
    Widget timelinePost() => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: ink),
                ),
                const SizedBox(width: 4),
                bar(16),
              ],
            ),
            const SizedBox(height: 4),
            Container(width: double.infinity, height: 14, color: image),
            const SizedBox(height: 4),
            Row(children: [bar(5), const SizedBox(width: 5), bar(5), const SizedBox(width: 5), bar(5)]),
          ],
        );

    // Manifest entry: index number + thin lines, one editorial column.
    Widget archiveEntry(int i) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  '00$i',
                  style: TextStyle(fontFamily: kAccountMonoFont, fontSize: 5.5, color: ink, letterSpacing: 1),
                ),
                const SizedBox(width: 4),
                Expanded(child: Divider(height: 1, color: dim, thickness: 1)),
              ],
            ),
            const SizedBox(height: 3),
            Container(width: double.infinity, height: 12, color: image),
            const SizedBox(height: 3),
            bar(20),
          ],
        );

    return Column(
      children: [
        if (layout == FeedLayout.timeline) ...[
          timelinePost(),
          const SizedBox(height: 10),
          timelinePost(),
        ],
        if (layout == FeedLayout.archive) ...[
          archiveEntry(1),
          const SizedBox(height: 8),
          archiveEntry(2),
        ],
      ],
    );
  }
}
