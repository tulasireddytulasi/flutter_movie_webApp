import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:moviewebapp/app/providers/auth_session.dart';
import 'package:moviewebapp/app/views/account_screen/widgets/account_action_row.dart';
import 'package:moviewebapp/app/views/account_screen/widgets/account_loading.dart';
import 'package:moviewebapp/app/views/account_screen/widgets/build_version_label.dart';
import 'package:moviewebapp/app/views/account_screen/widgets/feed_layout_row.dart';
import 'package:moviewebapp/app/views/account_screen/widgets/identity_header.dart';
import 'package:moviewebapp/app/views/account_screen/widgets/identity_top_bar.dart';
import 'package:moviewebapp/app/views/account_screen/widgets/monochrome_row.dart';
import 'package:moviewebapp/app/views/account_screen/widgets/no_identity_view.dart';
import 'package:moviewebapp/app/views/account_screen/widgets/terminate_session_dialog.dart';
import 'package:moviewebapp/app/views/dashboard/widgets/manifest_section_header.dart';
import 'package:provider/provider.dart';

/// Sci-fi "identity file" for the signed-in user: a dossier header,
/// system controls, session controls, and the build version.
class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});

  Future<void> _signOut(BuildContext context, AuthSession auth) async {
    if (!await showTerminateSessionDialog(context) || !context.mounted) return;
    final message = await auth.signOut();
    if (!context.mounted) return;
    if (message != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    } else {
      context.go('/');
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthSession>();
    final user = auth.state.data;
    final busy = auth.state.connectionState == ConnectionState.waiting;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
              children: [
                IdentityTopBar(active: user != null, title: user == null ? 'ACCOUNT' : 'IDENTITY FILE'),
                const SizedBox(height: 32),
                if (user == null)
                  busy ? const AccountLoading() : const NoIdentityView()
                else
                  IdentityHeader(user: user),
                const SizedBox(height: 40),
                const ManifestSectionHeader(title: '01  System', count: 0),
                const SizedBox(height: 8),
                const MonochromeRow(),
                const FeedLayoutRow(),
                if (user != null && user.labels.contains('admin')) ...[
                  AccountActionRow(label: 'UPLOADS', onTap: () => context.push('/uploads')),
                  AccountActionRow(label: 'THEME ROW IMAGES', onTap: () => context.push('/theme-uploads')),
                ],
                if (user != null) ...[
                  const SizedBox(height: 32),
                  const ManifestSectionHeader(title: '02  Session', count: 0),
                  const SizedBox(height: 8),
                  AccountActionRow(
                    label: 'TERMINATE SESSION',
                    danger: true,
                    onTap: busy ? null : () => _signOut(context, auth),
                  ),
                ],
                const SizedBox(height: 48),
                const BuildVersionLabel(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
