import 'package:flutter/material.dart';

/// Monospace empty / offline / error readout with a retry cue.
class ArchiveStatus extends StatelessWidget {
  const ArchiveStatus({super.key, required this.code, this.message, required this.onRetry});

  final String code;
  final String? message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              code,
              style: TextStyle(fontFamily: 'monospace', fontSize: 13, letterSpacing: 4, color: scheme.onSurface),
            ),
            const SizedBox(height: 10),
            Text(
              message ?? 'No blogs available yet.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'monospace',
                fontSize: 11,
                letterSpacing: 1,
                color: scheme.onSurface.withValues(alpha: 0.5),
              ),
            ),
            const SizedBox(height: 20),
            InkWell(
              onTap: onRetry,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(border: Border.all(color: scheme.onSurface.withValues(alpha: 0.4))),
                child: Text(
                  'RETRY ▷',
                  style: TextStyle(fontFamily: 'monospace', fontSize: 11, letterSpacing: 2, color: scheme.onSurface),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
