import 'package:flutter/material.dart';
import 'package:moviewebapp/app/views/account_screen/widgets/account_style.dart';
import 'package:moviewebapp/app/views/auth_screen/email_login_dialog.dart';

/// Shown when `/account` is opened without a session.
class NoIdentityView extends StatelessWidget {
  const NoIdentityView({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48),
      child: Column(
        children: [
          Text(
            'NO ACTIVE SESSION',
            style: TextStyle(
              fontFamily: kAccountMonoFont,
              fontSize: 12,
              letterSpacing: 3,
              color: scheme.onSurface.withValues(alpha: 0.5),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Sign in to access your account.',
            style: TextStyle(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 20),
          OutlinedButton(
            onPressed: () => showMovieLoginDialog(context),
            style: OutlinedButton.styleFrom(
              shape: const RoundedRectangleBorder(),
              side: BorderSide(color: scheme.onSurface.withValues(alpha: 0.4)),
            ),
            child: Text(
              'SIGN IN ▷',
              style: TextStyle(fontFamily: kAccountMonoFont, fontSize: 11, letterSpacing: 2, color: scheme.onSurface),
            ),
          ),
        ],
      ),
    );
  }
}
