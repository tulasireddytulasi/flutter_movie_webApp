import 'package:flutter/material.dart';
import 'package:moviewebapp/app/views/dark_archive_screen/archive_data.dart';
import 'package:moviewebapp/app/views/dark_archive_screen/widgets/emblem_painter.dart';

/// The standalone archive screen's header: a hairline-bottomed bar with a
/// back button at the left and a centered pentagram + title.
class ArchiveAppBar extends StatelessWidget {
  const ArchiveAppBar({super.key, this.onBack});

  final VoidCallback? onBack;

  static const title = 'THE DARK ARCHIVE';

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: ArchiveColors.boneFaint)),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              PentagramSeal(size: 14, color: ArchiveColors.crimson.withValues(alpha: 0.8)),
              const SizedBox(width: 10),
              Text(
                title,
                style: ArchiveFonts.mono(
                  fontSize: 12,
                  letterSpacing: 3,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          if (onBack != null)
            Align(
              alignment: Alignment.centerLeft,
              child: MouseRegion(
                cursor: SystemMouseCursors.click,
                child: GestureDetector(
                  onTap: onBack,
                  child: const Padding(
                    padding: EdgeInsets.all(6),
                    child: Icon(Icons.arrow_back, size: 22, color: ArchiveColors.blood, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
