import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:moviewebapp/app/core/responses/api_constants.dart';
import 'package:moviewebapp/app/core/widgets/desaturating_frame.dart';
import 'package:moviewebapp/app/providers/desaturation_provider.dart';
import 'package:provider/provider.dart';
import 'package:moviewebapp/app/core/routing/app_router.dart';
import 'package:moviewebapp/app/core/utils/assets_path.dart';

/// Sci-fi minimal "manifest" card: an index number, a portrait, and
/// hairline typography. Emphasis and desaturation follow the global
/// [DesaturationProvider] switch, not hover.
class ActorManifestCard extends StatelessWidget {
  const ActorManifestCard({
    super.key,
    required this.index,
    required this.actorId,
    required this.actorName,
    required this.profilePath,
    this.department,
    this.imageAspectRatio = 2 / 3,
  });

  final int index;
  final String actorId;
  final String actorName;
  final String profilePath;
  final String? department;
  final double imageAspectRatio;

  @override
  Widget build(BuildContext context) {
    final indexLabel = (index + 1).toString().padLeft(3, '0');
    final desaturated =
        context.select<DesaturationProvider, bool>((p) => p.enabled);
    final active = !desaturated;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () {
          context.push(
            '/people/${buildSeoSlug(actorId, actorName)}',
            extra: const {detailPresentationExtra: detailPresentationModal},
          );
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _ManifestIndex(index: indexLabel, active: active),
            const SizedBox(height: 8),
            Expanded(
              child: _ManifestPortrait(
                profilePath: profilePath,
                active: active,
                desaturated: desaturated,
                aspectRatio: imageAspectRatio,
              ),
            ),
            const SizedBox(height: 10),
            _ManifestCaption(
              name: actorName,
              department: department,
              active: active,
            ),
          ],
        ),
      ),
    );
  }
}

class _ManifestIndex extends StatelessWidget {
  const _ManifestIndex({required this.index, required this.active});

  final String index;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final color = active
        ? Theme.of(context).colorScheme.onSurface
        : Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.35);
    return Row(
      children: [
        AnimatedDefaultTextStyle(
          duration: const Duration(milliseconds: 200),
          style: TextStyle(
            fontFamily: 'monospace',
            fontSize: 11,
            letterSpacing: 2,
            color: color,
          ),
          child: Text(index),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            height: 1,
            color: color.withValues(alpha: active ? 0.8 : 0.25),
          ),
        ),
      ],
    );
  }
}

class _ManifestPortrait extends StatelessWidget {
  const _ManifestPortrait({
    required this.profilePath,
    required this.active,
    required this.desaturated,
    required this.aspectRatio,
  });

  final String profilePath;
  final bool active;
  final bool desaturated;
  final double aspectRatio;

  @override
  Widget build(BuildContext context) {
    final image = profilePath.isNotEmpty
        ? Image.network(
            ApiConstants.movieImageBaseUrlw500 + profilePath,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => _placeholder(),
          )
        : _placeholder();

    return DesaturatingFrame(
      desaturated: desaturated,
      active: active,
      aspectRatio: aspectRatio,
      child: image,
    );
  }

  Widget _placeholder() =>
      Image.asset(noProfilePic, fit: BoxFit.cover);
}

class _ManifestCaption extends StatelessWidget {
  const _ManifestCaption({
    required this.name,
    required this.department,
    required this.active,
  });

  final String name;
  final String? department;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AnimatedDefaultTextStyle(
          duration: const Duration(milliseconds: 200),
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.6,
            color: active
                ? scheme.onSurface
                : scheme.onSurface.withValues(alpha: 0.75),
          ),
          child: Text(
            name.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (department != null && department!.isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(
            department!.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 9,
              letterSpacing: 2.4,
              color: scheme.onSurface.withValues(alpha: 0.35),
            ),
          ),
        ],
      ],
    );
  }
}
