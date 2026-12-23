import 'package:flutter/material.dart';
import 'package:moviewebapp/app/views/account_screen/widgets/account_style.dart';

/// `LABEL    value   [TAG]` dossier line.
class IdentityField extends StatelessWidget {
  const IdentityField({
    super.key,
    required this.label,
    required this.value,
    this.emphasized = false,
    this.trailing,
    this.trailingActive = false,
  });

  final String label;
  final String value;
  final bool emphasized;
  final String? trailing;
  final bool trailingActive;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 88,
            child: Text(
              label,
              style: TextStyle(
                fontFamily: kAccountMonoFont,
                fontSize: 10,
                letterSpacing: 2,
                color: scheme.onSurface.withValues(alpha: 0.35),
              ),
            ),
          ),
          Flexible(
            child: Text(
              value,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: kAccountMonoFont,
                fontSize: emphasized ? 15 : 12,
                letterSpacing: emphasized ? 3 : 1,
                fontWeight: emphasized ? FontWeight.w600 : FontWeight.w400,
                color: scheme.onSurface.withValues(alpha: emphasized ? 1 : 0.8),
              ),
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                border: Border.all(
                  color: trailingActive ? scheme.primary : scheme.onSurface.withValues(alpha: 0.3),
                ),
              ),
              child: Text(
                trailing!,
                style: TextStyle(
                  fontFamily: kAccountMonoFont,
                  fontSize: 9,
                  letterSpacing: 1.5,
                  color: trailingActive ? scheme.primary : scheme.onSurface.withValues(alpha: 0.5),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
