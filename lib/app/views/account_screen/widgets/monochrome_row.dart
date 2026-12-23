import 'package:flutter/material.dart';
import 'package:moviewebapp/app/providers/desaturation_provider.dart';
import 'package:moviewebapp/app/views/account_screen/widgets/account_row.dart';
import 'package:provider/provider.dart';

/// `MONOCHROME MODE .......... [switch]` bound to the global B&W state.
class MonochromeRow extends StatelessWidget {
  const MonochromeRow({super.key});

  @override
  Widget build(BuildContext context) {
    final enabled = context.select<DesaturationProvider, bool>((p) => p.enabled);
    final provider = context.read<DesaturationProvider>();
    return AccountRow(
      label: 'MONOCHROME MODE',
      onTap: () => provider.setEnabled(!enabled),
      trailing: Transform.scale(
        scale: 0.8,
        child: Switch(value: enabled, onChanged: provider.setEnabled),
      ),
    );
  }
}
