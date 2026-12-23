import 'package:flutter/material.dart';
import 'package:moviewebapp/app/views/account_screen/widgets/account_style.dart';

/// Base hairline row: monospace label on the left, any [trailing] widget
/// on the right. Dims itself when [onTap] is null.
class AccountRow extends StatelessWidget {
  const AccountRow({super.key, required this.label, required this.trailing, this.onTap, this.color});

  final String label;
  final Widget trailing;
  final VoidCallback? onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final base = color ?? scheme.onSurface;
    return InkWell(
      onTap: onTap,
      child: Container(
        height: 52,
        padding: const EdgeInsets.only(left: 4),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: scheme.onSurface.withValues(alpha: 0.08))),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontFamily: kAccountMonoFont,
                  fontSize: 12,
                  letterSpacing: 2.5,
                  color: base.withValues(alpha: onTap == null ? 0.35 : 0.9),
                ),
              ),
            ),
            trailing,
          ],
        ),
      ),
    );
  }
}
