import 'package:flutter/material.dart';

import 'markdown_ast.dart';
import 'markdown_preview.dart';
import 'md_blog_details.dart';

class MdBlogPreview extends StatelessWidget {
  const MdBlogPreview({
    super.key,
    required this.details,
    required this.document,
    required this.themeInverted,
    required this.onToggleTheme,
  });

  final MdBlogDetails details;
  final MarkdownDocument document;
  final bool themeInverted;
  final VoidCallback onToggleTheme;

  @override
  Widget build(BuildContext context) {
    final currentBrightness = Theme.of(context).brightness;
    final brightness = themeInverted
        ? (currentBrightness == Brightness.light
              ? Brightness.dark
              : Brightness.light)
        : currentBrightness;
    final theme = ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFFE11D48),
        brightness: brightness,
      ),
      useMaterial3: true,
    );
    return Theme(
      data: theme,
      child: ColoredBox(
        color: theme.colorScheme.surfaceContainerLow,
        child: MarkdownPreview(
          document: document,
          header: _BlogHeader(details: details, onToggleTheme: onToggleTheme),
        ),
      ),
    );
  }
}

class _BlogHeader extends StatelessWidget {
  const _BlogHeader({required this.details, required this.onToggleTheme});

  final MdBlogDetails details;
  final VoidCallback onToggleTheme;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.outlineVariant)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (details.category.trim().isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE11D48),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    details.category.trim().toUpperCase(),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
              IconButton(
                tooltip: isDark ? 'Use light preview' : 'Use dark preview',
                onPressed: onToggleTheme,
                icon: Icon(
                  isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                ),
              ),
            ],
          ),
          if (details.title.trim().isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              details.title,
              style: theme.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w900,
                height: 1.2,
              ),
            ),
          ],
          if (details.coverUrl.trim().isNotEmpty) ...[
            const SizedBox(height: 20),
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: MarkdownNetworkImage(
                source: details.coverUrl.trim(),
                alt: details.title.trim(),
                cover: true,
              ),
            ),
          ],
          if (details.summary.trim().isNotEmpty) ...[
            const SizedBox(height: 20),
            Text(
              details.summary,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: colors.onSurfaceVariant,
                height: 1.5,
              ),
            ),
          ],
          const SizedBox(height: 20),
          Divider(height: 1, color: colors.outlineVariant),
          const SizedBox(height: 12),
          Text.rich(
            TextSpan(
              children: [
                const TextSpan(text: 'By '),
                TextSpan(
                  text: 'The Friday Movies Editorial',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: colors.onSurface,
                  ),
                ),
                const TextSpan(
                  text: '  \u2022  6 Min Read  \u2022  December 2026',
                ),
              ],
            ),
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
