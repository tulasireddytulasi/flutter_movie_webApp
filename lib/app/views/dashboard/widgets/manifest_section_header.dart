import 'package:flutter/material.dart';

/// Sci-fi section header used across dashboard lists: a monospace index
/// label, an entry count, and a hairline rule — replacing the old
/// red-accent-bar section titles.
class ManifestSectionHeader extends StatelessWidget {
  const ManifestSectionHeader({super.key, required this.title, required this.count});

  final String title;
  final int count;

  static const double _compactWidth = 480;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < _compactWidth;
        final titleText = Text(
          title.toUpperCase(),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontFamily: 'monospace',
            fontSize: 12,
            letterSpacing: compact ? 2 : 3,
            color: scheme.onSurface,
          ),
        );
        return Row(
          children: [
            if (compact)
              Expanded(child: titleText)
            else ...[
              titleText,
              const SizedBox(width: 14),
              Expanded(child: Divider(height: 1, thickness: 1, color: scheme.onSurface.withValues(alpha: 0.15))),
            ],
            if (count > 0) ...[
              const SizedBox(width: 14),
              Text(
                compact ? count.toString().padLeft(4, '0') : '${count.toString().padLeft(4, '0')} ENTRIES',
                style: TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 10,
                  letterSpacing: 2,
                  color: scheme.onSurface.withValues(alpha: 0.35),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}
