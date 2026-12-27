import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:moviewebapp/app/core/responses/appwrite_service.dart';
import 'package:moviewebapp/app/models/theme_row.dart';
import 'package:moviewebapp/app/views/dark_archive_screen/archive_data.dart';
import 'package:moviewebapp/app/views/dark_archive_screen/widgets/archive_app_bar.dart';
import 'package:moviewebapp/app/views/dark_archive_screen/widgets/haunted_hero_effects.dart';
import 'package:moviewebapp/app/views/dark_archive_screen/widgets/horror_archive_sections.dart';

class HorrorScreen2 extends StatefulWidget {
  const HorrorScreen2({super.key});

  @override
  State<HorrorScreen2> createState() => _HorrorScreen2State();
}

class _HorrorScreen2State extends State<HorrorScreen2> {
  late Future<List<ThemeRow>> _hero = _fetchHero();

  Future<List<ThemeRow>> _fetchHero() async {
    final rows = await AppwriteService().fetchThemeRows(1);
    return rows.map(ThemeRow.fromJson).where((row) => row.isActive && row.imageUrl.isNotEmpty).toList();
  }

  void _retry() => setState(() => _hero = _fetchHero());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ArchiveColors.bg,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(60),
        child: ColoredBox(
          color: ArchiveColors.bg,
          child: SafeArea(
            bottom: false,
            child: ArchiveAppBar(
              onBack: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go('/');
                }
              },
            ),
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            children: [
              LayoutBuilder(
                builder: (context, constraints) {
                  final compact = constraints.maxWidth < 600;
                  final height = (constraints.maxWidth * 0.4).clamp(380.0, 640.0).toDouble();
                  return SizedBox(
                    height: height,
                    width: double.infinity,
                    child: ClipRect(
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          FutureBuilder<List<ThemeRow>>(
                            future: _hero,
                            builder: (context, snapshot) {
                              if (snapshot.connectionState != ConnectionState.done) {
                                return const Center(
                                  child: SizedBox.square(
                                    dimension: 22,
                                    child: CircularProgressIndicator(strokeWidth: 1.5, color: ArchiveColors.blood),
                                  ),
                                );
                              }
                              final rows = snapshot.data;
                              if (snapshot.hasError || rows == null || rows.isEmpty) {
                                return _HeroUnavailable(onRetry: _retry);
                              }
                              return Stack(
                                fit: StackFit.expand,
                                children: [
                                  ScrollConfiguration(
                                    behavior: ScrollConfiguration.of(context).copyWith(
                                      dragDevices: {
                                        ...ScrollConfiguration.of(context).dragDevices,
                                        PointerDeviceKind.mouse,
                                      },
                                    ),
                                    child: PageView.builder(
                                      itemCount: rows.length,
                                      itemBuilder: (context, index) {
                                        final row = rows[index];
                                        return RepaintBoundary(
                                          child: Image.network(
                                            row.imageUrl,
                                            fit: BoxFit.cover,
                                            alignment: Alignment.center,
                                            semanticLabel: row.title,
                                            errorBuilder: (_, error, stackTrace) => _HeroUnavailable(onRetry: _retry),
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                  const HauntedHeroEffects(),
                                ],
                              );
                            },
                          ),
                          const IgnorePointer(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [Color(0x220A0507), Color(0x000A0507), Color(0x330A0507), ArchiveColors.bg],
                                  stops: [0, 0.45, 0.7, 1],
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            left: compact ? 20 : 40,
                            right: compact ? 20 : 40,
                            bottom: 24,
                            child: IgnorePointer(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'ARCHIVUM OCCULTUM · GRIMORIUM CINEMATICUM',
                                    textAlign: TextAlign.center,
                                    style: ArchiveFonts.mono(
                                      fontSize: compact ? 8 : 10,
                                      letterSpacing: compact ? 2 : 4,
                                      color: ArchiveColors.crimson,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      'CASTELLANUM',
                                      style: ArchiveFonts.serif(
                                        fontSize: compact ? 34 : 56,
                                        letterSpacing: compact ? 6 : 12,
                                        fontWeight: FontWeight.w600,
                                        shadows: const [Shadow(color: Colors.black, blurRadius: 18)],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    'Vampires. Haunted houses. Things best left unseen.',
                                    textAlign: TextAlign.center,
                                    style: ArchiveFonts.mono(
                                      fontSize: compact ? 7 : 9,
                                      letterSpacing: compact ? 1.5 : 3,
                                      color: ArchiveColors.boneDim,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              const HorrorArchiveSections(),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeroUnavailable extends StatelessWidget {
  const _HeroUnavailable({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('The archive image is unavailable.', style: ArchiveFonts.mono()),
          const SizedBox(height: 8),
          TextButton(
            onPressed: onRetry,
            child: Text('RETRY', style: ArchiveFonts.mono(color: ArchiveColors.crimson)),
          ),
        ],
      ),
    );
  }
}
