import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:moviewebapp/app/providers/auth_session.dart';
import 'package:provider/provider.dart';

class MovieAccountButton extends StatelessWidget {
  const MovieAccountButton({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthSession>(
      builder: (context, auth, child) {
        final user = auth.state.data;
        return IconButton(
          tooltip: 'Account',
          onPressed: () => context.push('/account'),
          icon: user == null
              ? const Icon(Icons.person_outline)
              : CircleAvatar(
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
