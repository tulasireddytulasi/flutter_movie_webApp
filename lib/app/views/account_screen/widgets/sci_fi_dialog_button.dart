import 'package:flutter/material.dart';
import 'package:moviewebapp/app/views/account_screen/widgets/account_style.dart';

/// Square hairline-bordered monospace button used in sci-fi dialogs.
class SciFiDialogButton extends StatelessWidget {
  const SciFiDialogButton({super.key, required this.label, required this.color, required this.onTap});

  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(border: Border.all(color: color.withValues(alpha: 0.5))),
        child: Text(
          label,
          style: TextStyle(fontFamily: kAccountMonoFont, fontSize: 11, letterSpacing: 2.5, color: color),
        ),
      ),
    );
  }
}
