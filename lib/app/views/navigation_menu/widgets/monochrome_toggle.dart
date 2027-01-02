import 'package:flutter/material.dart';
import 'package:moviewebapp/app/bloc/settings/settings_bloc.dart';
import 'package:provider/provider.dart';

/// Global monochrome toggle. [showLabel] renders the "B&W" switch used in
/// the desktop app bar; otherwise a compact icon button for mobile.
class MonochromeToggle extends StatelessWidget {
  const MonochromeToggle({super.key, this.showLabel = true, this.color});

  final bool showLabel;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final enabled = context.select<SettingsBloc, bool>((b) => b.state.monochrome);
    final bloc = context.read<SettingsBloc>();
    final idleColor =
        color ?? Theme.of(context).colorScheme.onSurfaceVariant;

    if (!showLabel) {
      return IconButton(
        tooltip: 'Toggle monochrome',
        onPressed: () => bloc.add(MonochromeChanged(!enabled)),
        icon: Icon(
          enabled ? Icons.invert_colors : Icons.invert_colors_off,
          color: idleColor,
        ),
      );
    }

    return Tooltip(
      message: 'Toggle monochrome',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'B&W',
            style: TextStyle(
              fontFamily: 'monospace',
              fontSize: 11,
              letterSpacing: 1.5,
              color: idleColor,
            ),
          ),
          Transform.scale(
            scale: 0.75,
            child: Switch(
              value: enabled,
              onChanged: (value) => bloc.add(MonochromeChanged(value)),
            ),
          ),
        ],
      ),
    );
  }
}
