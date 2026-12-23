import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:moviewebapp/app/providers/auth_session.dart';
import 'package:moviewebapp/app/views/auth_screen/email_login_dialog.dart';
import 'package:provider/provider.dart';

class MovieAccountButton extends StatelessWidget {
  const MovieAccountButton({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthSession>(
      builder: (context, auth, child) {
        final session = auth.state;
        if (session.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)),
          );
        }
        if (session.hasError) {
          return TextButton.icon(
            onPressed: auth.refresh,
            icon: const Icon(Icons.refresh),
            label: const Text('Retry login status'),
          );
        }
        final user = session.data;
        if (user == null) {
          return InkWell(
            onTap: () => showMovieLoginDialog(context),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                border: Border.all(
                  color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.4),
                ),
              ),
              child: Text(
                'LOGIN ▷',
                style: TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 11,
                  letterSpacing: 2,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ),
          );
        }
        return IconButton(
          tooltip: 'Identity file',
          onPressed: () => context.push('/account'),
          icon: CircleAvatar(
            radius: 15,
            backgroundColor: Theme.of(context).colorScheme.primary,
            child: user.email.isEmpty
                ? Icon(Icons.person, size: 18, color: Theme.of(context).colorScheme.onPrimary)
                : Text(
                    user.email[0].toUpperCase(),
                    style: TextStyle(color: Theme.of(context).colorScheme.onPrimary, fontWeight: FontWeight.w700),
                  ),
          ),
        );
      },
    );
  }
}
