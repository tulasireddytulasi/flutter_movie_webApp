import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:moviewebapp/app/core/responses/api_constants.dart';
import 'package:moviewebapp/app/core/widgets/desaturating_frame.dart';
import 'package:moviewebapp/app/bloc/settings/settings_bloc.dart';
import 'package:provider/provider.dart';
import 'package:moviewebapp/app/core/routing/app_router.dart';
import 'package:moviewebapp/app/core/utils/assets_path.dart';

/// Sci-fi minimal "manifest" card: an index number, a portrait, and
/// hairline typography. Emphasis and desaturation follow the global
/// [SettingsBloc] monochrome switch, not hover.
class ActorManifestCard extends StatefulWidget {
  const ActorManifestCard({
    super.key,
    required this.index,
    required this.actorId,
    required this.actorName,
    required this.profilePath,
    this.department,
    this.imageAspectRatio = 2 / 3,
    this.colorOnHover = false,
  });

  final int index;
  final String actorId;
  final String actorName;
  final String profilePath;
  final String? department;
  final double imageAspectRatio;
  final bool colorOnHover;

  @override
  State<ActorManifestCard> createState() => _ActorManifestCardState();
}

class _ActorManifestCardState extends State<ActorManifestCard> {
  final _interaction = ValueNotifier<({bool hovered, bool focused})>((hovered: false, focused: false));

  @override
  void dispose() {
    _interaction.dispose();
    super.dispose();
  }

  void _open() => context.push(
    '/people/${buildSeoSlug(widget.actorId, widget.actorName)}',
    extra: const {detailPresentationExtra: detailPresentationModal},
  );

  @override
  Widget build(BuildContext context) {
    final desaturated = context.select<SettingsBloc, bool>((b) => b.state.monochrome);
    return ValueListenableBuilder(
      valueListenable: _interaction,
      builder: (context, interaction, child) =>
          _buildCard(context, desaturated, interaction.hovered || interaction.focused),
    );
  }

  Widget _buildCard(BuildContext context, bool desaturated, bool highlighted) {
    final indexLabel = (widget.index + 1).toString().padLeft(3, '0');
    final active = !desaturated;
    return FocusableActionDetector(
      mouseCursor: SystemMouseCursors.click,
      onShowHoverHighlight: (value) => _interaction.value = (hovered: value, focused: _interaction.value.focused),
      onFocusChange: (value) => _interaction.value = (hovered: _interaction.value.hovered, focused: value),
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) {
            _open();
            return null;
          },
        ),
      },
      child: Semantics(
        button: true,
        label: widget.actorName,
        child: GestureDetector(
          onTap: _open,
          behavior: HitTestBehavior.opaque,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _ManifestIndex(index: indexLabel, active: active, highlighted: highlighted),
              const SizedBox(height: 8),
              Expanded(
                child: _ManifestPortrait(
                  profilePath: widget.profilePath,
                  active: active,
                  highlighted: highlighted,
                  desaturated: desaturated && !(widget.colorOnHover && _interaction.value.hovered),
                  aspectRatio: widget.imageAspectRatio,
                  borderWidth: widget.colorOnHover && _interaction.value.hovered ? 2 : 1,
                ),
              ),
              const SizedBox(height: 10),
              _ManifestCaption(
                name: widget.actorName,
                department: widget.department,
                active: active,
                highlighted: highlighted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ManifestIndex extends StatelessWidget {
  const _ManifestIndex({required this.index, required this.active, required this.highlighted});

  final String index;
  final bool active;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = highlighted ? scheme.primary : scheme.onSurface.withValues(alpha: active ? 1 : 0.35);
    return Row(
      children: [
        AnimatedDefaultTextStyle(
          duration: const Duration(milliseconds: 200),
          style: TextStyle(fontFamily: 'monospace', fontSize: 11, letterSpacing: 2, color: color),
          child: Text(index),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            height: 1,
            color: highlighted ? scheme.primary : color.withValues(alpha: active ? 0.8 : 0.25),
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
    required this.highlighted,
    required this.desaturated,
    required this.aspectRatio,
    required this.borderWidth,
  });

  final String profilePath;
  final bool active;
  final bool highlighted;
  final bool desaturated;
  final double aspectRatio;
  final double borderWidth;

  @override
  Widget build(BuildContext context) {
    final image = profilePath.isNotEmpty
        ? Image.network(
            ApiConstants.movieImageBaseUrlw500 + profilePath,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => _placeholder(),
          )
        : _placeholder();

    final theme = Theme.of(context);
    final borderColor = highlighted
        ? theme.colorScheme.primary
        : active
        ? theme.colorScheme.onSurface.withValues(alpha: 0.6)
        : theme.dividerColor.withValues(alpha: 0.15);
    return TweenAnimationBuilder<Color?>(
      tween: ColorTween(end: borderColor),
      duration: const Duration(milliseconds: 200),
      child: RepaintBoundary(child: image),
      builder: (context, color, child) => DesaturatingFrame(
        desaturated: desaturated,
        active: true,
        activeBorderColor: color,
        borderWidth: borderWidth,
        aspectRatio: aspectRatio,
        child: child!,
      ),
    );
  }

  Widget _placeholder() => Image.asset(noProfilePic, fit: BoxFit.cover);
}

class _ManifestCaption extends StatelessWidget {
  const _ManifestCaption({
    required this.name,
    required this.department,
    required this.active,
    required this.highlighted,
  });

  final String name;
  final String? department;
  final bool active;
  final bool highlighted;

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
            color: highlighted ? scheme.primary : scheme.onSurface.withValues(alpha: active ? 1 : 0.75),
          ),
          child: Text(name.toUpperCase(), maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
        if (department != null && department!.isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(
            department!.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 9, letterSpacing: 2.4, color: scheme.onSurface.withValues(alpha: 0.35)),
          ),
        ],
      ],
    );
  }
}
