import 'package:flutter/material.dart';
import 'package:moviewebapp/app/views/dark_archive_screen/archive_data.dart';

/// The mockup's mono top bar: logo left, numbered nav items, HORROR active.
/// Includes a back button so the pushed route can be dismissed.
class ArchiveAppBar extends StatelessWidget {
  const ArchiveAppBar({super.key, this.onBack});

  final VoidCallback? onBack;

  static const _items = ['HOME', 'MOVIES', 'PEOPLE', 'BLOGS', 'HORROR'];
  static const _activeIndex = 4;

  @override
  Widget build(BuildContext context) {
    final narrow = MediaQuery.sizeOf(context).width < 700;
    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: ArchiveColors.boneFaint)),
      ),
      child: Row(
        children: [
          if (onBack != null)
            GestureDetector(
              onTap: onBack,
              child: const Padding(
                padding: EdgeInsets.only(right: 16),
                child: Icon(Icons.arrow_back, size: 16, color: ArchiveColors.boneDim),
              ),
            ),
          Text(
            'THE FRIDAY MOVIES',
            style: ArchiveFonts.mono(
              fontSize: 12,
              letterSpacing: 3,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 28),
          if (!narrow)
            Expanded(
              child: Row(
                children: List.generate(_items.length, (i) {
                  final active = i == _activeIndex;
                  return Padding(
                    padding: const EdgeInsets.only(right: 26),
                    child: Container(
                      padding: const EdgeInsets.only(bottom: 4),
                      decoration: BoxDecoration(
                        border: active
                            ? const Border(bottom: BorderSide(color: ArchiveColors.crimson))
                            : null,
                      ),
                      child: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: '0${i + 1} ',
                              style: TextStyle(
                                color: active
                                    ? ArchiveColors.crimson
                                    : ArchiveColors.bone.withValues(alpha: 0.2),
                              ),
                            ),
                            TextSpan(text: _items[i]),
                          ],
                        ),
                        style: ArchiveFonts.mono(
                          fontSize: 11,
                          letterSpacing: 2,
                          color: active ? ArchiveColors.crimson : ArchiveColors.boneDim,
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
        ],
      ),
    );
  }
}
