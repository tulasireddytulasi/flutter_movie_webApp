import 'package:flutter/material.dart';
import 'package:moviewebapp/app/views/account_screen/widgets/account_style.dart';
import 'package:moviewebapp/app/views/account_screen/widgets/sci_fi_dialog_button.dart';

/// Shows [TerminateSessionDialog]; resolves `true` only when confirmed.
Future<bool> showTerminateSessionDialog(BuildContext context) async {
  final confirmed = await showDialog<bool>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.8),
    builder: (_) => const TerminateSessionDialog(),
  );
  return confirmed ?? false;
}

/// Blade Runner-style confirmation: hairline frame, warning header,
/// and two monospace actions. Pops `true` to terminate.
class TerminateSessionDialog extends StatelessWidget {
  const TerminateSessionDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final muted = scheme.onSurface.withValues(alpha: 0.5);
    return Dialog(
      backgroundColor: scheme.surface,
      shape: RoundedRectangleBorder(side: BorderSide(color: scheme.error.withValues(alpha: 0.6))),
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 22, 24, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(width: 6, height: 6, color: scheme.error),
                  const SizedBox(width: 8),
                  Text(
                    'WARNING',
                    style: TextStyle(fontFamily: kAccountMonoFont, fontSize: 10, letterSpacing: 3, color: scheme.error),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: Divider(height: 1, thickness: 1, color: scheme.error.withValues(alpha: 0.3))),
                ],
              ),
              const SizedBox(height: 18),
              Text(
                'TERMINATE SESSION?',
                style: TextStyle(
                  fontFamily: kAccountMonoFont,
                  fontSize: 15,
                  letterSpacing: 3,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurface,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Your identity will be disconnected from this terminal.',
                style: TextStyle(
                  fontFamily: kAccountMonoFont,
                  fontSize: 11,
                  height: 1.6,
                  letterSpacing: 0.5,
                  color: muted,
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: SciFiDialogButton(
                      label: 'ABORT',
                      color: scheme.onSurface,
                      onTap: () => Navigator.of(context).pop(false),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SciFiDialogButton(
                      label: 'TERMINATE ▷',
                      color: scheme.error,
                      onTap: () => Navigator.of(context).pop(true),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
