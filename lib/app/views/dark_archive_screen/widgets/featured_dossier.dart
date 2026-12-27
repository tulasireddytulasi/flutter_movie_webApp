import 'package:flutter/material.dart';
import 'package:moviewebapp/app/views/dark_archive_screen/archive_data.dart';
import 'package:moviewebapp/app/views/dark_archive_screen/widgets/arch_card.dart';

/// The featured creature dossier (from v3): an arch thumbnail beside the
/// kicker/name/description/CTA stack, separated by a hairline top border.
class FeaturedDossier extends StatelessWidget {
  const FeaturedDossier({super.key});

  @override
  Widget build(BuildContext context) {
    final narrow = MediaQuery.sizeOf(context).width < 600;
    return Container(
      margin: const EdgeInsets.only(top: 40),
      padding: const EdgeInsets.only(top: 34, bottom: 8),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: ArchiveColors.boneFaint)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const SizedBox(width: 148, child: ArchFrame(width: 148, label: 'NOSFERATU')),
          const SizedBox(width: 28),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'CREATURE OF THE NIGHT — FILE I',
                  style: ArchiveFonts.mono(
                    fontSize: 10,
                    letterSpacing: 3,
                    color: ArchiveColors.crimson,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'COUNT DRACULA',
                  style: ArchiveFonts.serif(
                    fontSize: narrow ? 22 : 30,
                    letterSpacing: narrow ? 4 : 8,
                  ),
                ),
                const SizedBox(height: 10),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 540),
                  child: Text(
                    'THE FIRST ENTRY OF THE ARCHIVE. SIGHTED 1897, CARPATHIAN '
                    'MOUNTAINS. DO NOT APPROACH AFTER SUNSET. DO NOT ACCEPT '
                    'INVITATIONS TO THE CASTLE.',
                    style: ArchiveFonts.mono(
                      fontSize: 11,
                      letterSpacing: 1,
                      height: 1.9,
                      color: ArchiveColors.boneDim,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'OPEN THE DOSSIER ▷',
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
