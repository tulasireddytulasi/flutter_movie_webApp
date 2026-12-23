import 'package:flutter/material.dart';
import 'package:moviewebapp/app/views/account_screen/widgets/account_row.dart';
import 'package:moviewebapp/app/views/account_screen/widgets/account_style.dart';

/// `LABEL ............................ ▷` tappable action line.
class AccountActionRow extends StatelessWidget {
  const AccountActionRow({super.key, required this.label, required this.onTap, this.danger = false});

  final String label;
  final VoidCallback? onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = danger ? scheme.error : scheme.onSurface;
    return AccountRow(
      label: label,
      color: color,
      onTap: onTap,
      trailing: Padding(
        padding: const EdgeInsets.only(right: 12),
        child: Text('▷', style: TextStyle(fontFamily: kAccountMonoFont, fontSize: 14, color: color)),
      ),
    );
  }
}
