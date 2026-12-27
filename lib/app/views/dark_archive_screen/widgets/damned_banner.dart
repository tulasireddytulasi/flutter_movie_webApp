import 'package:flutter/material.dart';
import 'package:moviewebapp/app/views/dark_archive_screen/archive_data.dart';

/// The "ENTRY 666" banner (from v5): a sealed file with the giant ghosted
/// numeral bleeding off the bottom-right corner.
class DamnedBanner extends StatelessWidget {
  const DamnedBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 64),
      clipBehavior: Clip.hardEdge,
      decoration: BoxDecoration(
        border: Border.all(color: ArchiveColors.crimson.withValues(alpha: 0.35)),
        gradient: const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          transform: GradientRotation(100 * 3.14159 / 180),
          colors: [Color(0x247D1018), Colors.transparent],
          stops: [0.0, 0.55],
        ),
      ),
      child: Stack(
        children: [
          // ::before — the giant ghosted 666.
          Positioned(
            right: -10,
            bottom: -48,
            child: Text(
              '666',
              style: ArchiveFonts.serif(
                fontSize: 130,
                letterSpacing: -6,
                color: ArchiveColors.crimson.withValues(alpha: 0.08),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 26),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'ENTRY 666 — SEALED TWICE',
                  style: ArchiveFonts.mono(
                    fontSize: 9,
                    letterSpacing: 3,
                    color: ArchiveColors.crimson,
                  ),
                ),
                const SizedBox(height: 6),
                Text('THE FIRST OMEN', style: ArchiveFonts.serif(fontSize: 26, letterSpacing: 7)),
                const SizedBox(height: 8),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: Text(
                    'THREE SIGILS BROKEN. THE FILE OPENS ITSELF AT 3AM AND '
                    'COUNTS THE READER\'S TEETH. VIEW ONLY WITH A PRIEST PRESENT.',
                    style: ArchiveFonts.mono(
                      fontSize: 10,
                      letterSpacing: 1,
                      height: 1.9,
                      color: ArchiveColors.boneDim,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'BREAK THE SECOND SEAL ▷',
                  style: ArchiveFonts.mono(
                    fontSize: 10,
                    letterSpacing: 2.5,
                    color: ArchiveColors.crimson,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
