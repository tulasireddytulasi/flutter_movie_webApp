import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Palette and chapter data for the Dark Archive (design mockup v6 —
/// "CASTELLANUM · INFERNUM"). Colors are lifted 1:1 from the mockup's
/// CSS custom properties.
abstract final class ArchiveColors {
  static const bg = Color(0xFF0A0507);
  static const bone = Color(0xFFD8CBBA);
  static const boneDim = Color(0x66D8CBBA);
  static const boneFaint = Color(0x21D8CBBA);
  static const blood = Color(0xFF7D1018);
  static const crimson = Color(0xFFCF2A1F);
  static const ember = Color(0xFFFF5A1F);
  static const silver = Color(0xFF8A92A0);
}

/// Text style helpers matching the mockup's two families: the serif display
/// face (Cinzel standing in for Georgia) and the mono dossier face.
abstract final class ArchiveFonts {
  static TextStyle serif({
    double fontSize = 14,
    double letterSpacing = 0,
    Color color = ArchiveColors.bone,
    FontWeight fontWeight = FontWeight.w400,
    List<Shadow>? shadows,
  }) => GoogleFonts.cinzel(
    fontSize: fontSize,
    letterSpacing: letterSpacing,
    color: color,
    fontWeight: fontWeight,
    shadows: shadows,
  );

  static TextStyle mono({
    double fontSize = 10,
    double letterSpacing = 1,
    Color color = ArchiveColors.bone,
    FontWeight fontWeight = FontWeight.w400,
    double? height,
    List<Shadow>? shadows,
  }) => GoogleFonts.jetBrainsMono(
    fontSize: fontSize,
    letterSpacing: letterSpacing,
    color: color,
    fontWeight: fontWeight,
    height: height,
    shadows: shadows,
  );
}

/// Which emblem a chapter header shows. Painted by `EmblemPainter`.
enum ArchiveEmblem { bat, wolf, cross, coffin, moon, pentagram, eye, horn, goat, gate }

/// One chapter of the archive: a themed horizontal row of file cards.
class ArchiveChapter {
  const ArchiveChapter({
    required this.roman,
    required this.latin,
    required this.title,
    required this.emblem,
    required this.count,
    required this.lore,
    required this.items,
    this.genreId,
  });

  final String roman;
  final String latin;
  final String title;
  final ArchiveEmblem emblem;
  final String count;
  final String lore;
  final List<String> items;

  /// When set, the row fetches live movies for this genre id from Appwrite
  /// (27 = horror) instead of showing the static [items].
  final int? genreId;
}

const archiveChapters = <ArchiveChapter>[
  ArchiveChapter(
    roman: 'I',
    latin: 'VAMPYRI',
    title: 'VAMPIRIC BLOODLINES',
    emblem: ArchiveEmblem.bat,
    count: '0009 FILES',
    lore: 'Entries sealed in coffins. Transylvania · London · Whitby.',
    items: [
      'DRACULA',
      'NOSFERATU',
      'INTERVIEW',
      'LET THE RIGHT',
      'SALEMS LOT',
      'LOST BOYS',
      'BRAM STOKERS',
      'VAN HELSING',
      'TWILIGHT',
    ],
    genreId: 27,
  ),
  ArchiveChapter(
    roman: 'II',
    latin: 'LYCANTHROPI',
    title: 'LYCANTHROPIC',
    emblem: ArchiveEmblem.wolf,
    count: '0007 FILES',
    lore: 'Sightings cluster at full moon. Do not walk the moors alone.',
    items: ['AM WEREWOLF', 'THE HOWLING', 'DOG SOLDIERS', 'GINGER SNAPS', 'THE CURSED', 'SILVER BULLET', 'WOLF COP'],
  ),
  ArchiveChapter(
    roman: 'III',
    latin: 'VENATORES',
    title: 'MONSTER HUNTERS',
    emblem: ArchiveEmblem.cross,
    count: '0006 FILES',
    lore: 'Files kept by those who hunt what hunts us.',
    items: ['VAN HELSING', 'DRACULA UNTOLD', 'AB LINCOLN', 'BLADE', 'CONSTANTINE', 'HELLBOY'],
  ),
  ArchiveChapter(
    roman: 'IV',
    latin: 'ANTIQUUM',
    title: 'THE OLD WORLD',
    emblem: ArchiveEmblem.coffin,
    count: '0008 FILES',
    lore: 'Period entries. Carriages, fog, and things buried too shallow.',
    items: [
      'NOSFERATU',
      'THE OTHERS',
      'CRIMSON PEAK',
      'THE LANTERN',
      'SLEEPY HOLLOW',
      'BROTHERHOOD',
      'RAVEN',
      'BLACK SUNDAY',
    ],
  ),
  ArchiveChapter(
    roman: 'V',
    latin: 'LUNA',
    title: 'MOONLIT HORROR',
    emblem: ArchiveEmblem.moon,
    count: '0010 FILES',
    lore: 'Everything in this chapter happens after dark.',
    items: [
      'THE WITCH',
      'THE THING',
      '30 DAYS',
      'DAWN DEAD',
      'NEAR DARK',
      'FROM DUSK',
      'DAYBREAKERS',
      'MARTIN',
      'VILLAGE',
      'KINGDOM',
    ],
  ),
  ArchiveChapter(
    roman: 'VI',
    latin: 'SATANAS',
    title: 'THE ADVERSARY',
    emblem: ArchiveEmblem.pentagram,
    count: '0009 FILES',
    lore: 'Entries recovered from the chapel basement. Handle with relics.',
    items: [
      'THE EXORCIST',
      'HEREDITARY',
      'THE OMEN',
      'ROSEMARY',
      'THE WITCH',
      'LATE NIGHT',
      '7TH CIRCLE',
      'END OF DAYS',
      'THE NINTH',
    ],
  ),
  ArchiveChapter(
    roman: 'VII',
    latin: 'POSSESSIO',
    title: 'POSSESSION',
    emblem: ArchiveEmblem.eye,
    count: '0008 FILES',
    lore: 'The subject is no longer the subject. Documented after exposure.',
    items: [
      'THE MEDIUM',
      'INCANTATION',
      'POSSESSION',
      'EXORCIST III',
      'LAST EXORCISM',
      'WAILING',
      'CONSTANTINE',
      'DELIVER US',
    ],
  ),
  ArchiveChapter(
    roman: 'VIII',
    latin: 'RITUALES',
    title: 'RITUALS & CULTS',
    emblem: ArchiveEmblem.horn,
    count: '0007 FILES',
    lore: 'Where two or more gather, something else attends.',
    items: ['THE VOID', 'HERETIC', 'HOUSE OF DEVIL', 'BURNING WICKER', 'ST MARTHA', 'INVOKE', 'LORD SALEM'],
  ),
  ArchiveChapter(
    roman: 'IX',
    latin: 'DEMONIA',
    title: 'CREATURES OF HELL',
    emblem: ArchiveEmblem.goat,
    count: '0007 FILES',
    lore: 'Cross-referenced with Chapter VI. Do not read both in one night.',
    items: ['PUMPKINHEAD', 'NIGHTBREED', 'SPECIES', 'PHANTASM', 'JACOBS', 'THE GATE', 'EVENT HORIZON'],
  ),
  ArchiveChapter(
    roman: 'X',
    latin: 'DAMNATI',
    title: 'THE DAMNED',
    emblem: ArchiveEmblem.gate,
    count: '0007 FILES',
    lore: 'Final chapter. What is filed here cannot be unfiled.',
    items: ['JACOBS LADDER', 'HELLRAISER', 'DANTE 09', 'SANCTION', 'CLIVE BARKER', 'TORTURED', 'SLUMBER'],
  ),
];
