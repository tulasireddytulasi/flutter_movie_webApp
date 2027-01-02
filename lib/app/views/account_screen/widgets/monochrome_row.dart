import 'package:flutter/material.dart';
import 'package:moviewebapp/app/bloc/settings/settings_bloc.dart';
import 'package:moviewebapp/app/views/account_screen/widgets/account_row.dart';
import 'package:provider/provider.dart';

/// `MONOCHROME MODE .......... [switch]` bound to the global B&W setting.
class MonochromeRow extends StatelessWidget {
  const MonochromeRow({super.key});

  @override
  Widget build(BuildContext context) {
    final enabled = context.select<SettingsBloc, bool>((b) => b.state.monochrome);
    final bloc = context.read<SettingsBloc>();
    return AccountRow(
      label: 'MONOCHROME MODE',
      onTap: () => bloc.add(MonochromeChanged(!enabled)),
      trailing: Transform.scale(
        scale: 0.8,
        child: Switch(
          value: enabled,
          onChanged: (value) => bloc.add(MonochromeChanged(value)),
        ),
      ),
    );
  }
}
