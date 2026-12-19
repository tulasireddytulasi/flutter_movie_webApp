import 'package:flutter/material.dart';

/// Header for the sci-fi manifest screen: oversized hairline title,
/// a subtitle with the loaded profile count, and a rule line.
class ManifestHeader extends StatelessWidget {
  const ManifestHeader({
    super.key,
    required this.title,
    required this.loadedCount,
    this.countLabel = 'PROFILES INDEXED',
  });

  final String title;
  final int loadedCount;
  final String countLabel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 42,
            fontWeight: FontWeight.w200,
            letterSpacing: 12,
            color: scheme.onSurface,
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Text(
              '${loadedCount.toString().padLeft(4, '0')} $countLabel',
              style: TextStyle(
                fontFamily: 'monospace',
                fontSize: 11,
                letterSpacing: 3,
                color: scheme.onSurface.withValues(alpha: 0.4),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Container(
                height: 1,
                color: scheme.onSurface.withValues(alpha: 0.15),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}
