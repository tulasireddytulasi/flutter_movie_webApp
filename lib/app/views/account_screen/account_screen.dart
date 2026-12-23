import 'package:appwrite/models.dart' as models;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:moviewebapp/app/providers/auth_session.dart';
import 'package:moviewebapp/app/providers/desaturation_provider.dart';
import 'package:moviewebapp/app/views/auth_screen/email_login_dialog.dart';
import 'package:moviewebapp/app/views/dashboard/widgets/manifest_section_header.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';

final Future<PackageInfo> _packageInfo = PackageInfo.fromPlatform();

const _mono = 'monospace';

/// Sci-fi "identity file" for the signed-in user: a dossier header,
/// system controls, session controls, and the build version.
class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});

  Future<void> _signOut(BuildContext context, AuthSession auth) async {
    final confirmed = await showDialog<bool>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.8),
      builder: (_) => const _TerminateDialog(),
    );
    if (confirmed != true || !context.mounted) return;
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
                _TopBar(active: user != null),
                const SizedBox(height: 32),
                if (user == null)
                  busy ? const _Loading() : const _NoIdentity()
                else ...[
                  _IdentityHeader(user: user),
                  const SizedBox(height: 40),
                  const ManifestSectionHeader(title: '01  System', count: 0),
                  const SizedBox(height: 8),
                  const _MonochromeRow(),
                  _ActionRow(label: 'UPLOADS', onTap: () => context.push('/uploads')),
                  const SizedBox(height: 32),
                  const ManifestSectionHeader(title: '02  Session', count: 0),
                  const SizedBox(height: 8),
                  _ActionRow(
                    label: 'TERMINATE SESSION',
                    danger: true,
                    onTap: busy ? null : () => _signOut(context, auth),
                  ),
                ],
                const SizedBox(height: 48),
                const _BuildVersion(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// `◁  IDENTITY FILE ──────── STATUS: ACTIVE`
class _TopBar extends StatelessWidget {
  const _TopBar({required this.active});

  final bool active;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final statusColor = active ? scheme.primary : scheme.onSurface.withValues(alpha: 0.35);
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 520;
        final title = Text(
          'IDENTITY FILE',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontFamily: _mono,
            fontSize: compact ? 12 : 13,
            letterSpacing: compact ? 2 : 3,
            color: scheme.onSurface,
          ),
        );
        final status = Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 6, height: 6, color: statusColor),
            const SizedBox(width: 6),
            Text(
              compact ? (active ? 'ACTIVE' : 'OFFLINE') : (active ? 'STATUS: ACTIVE' : 'STATUS: OFFLINE'),
              style: TextStyle(fontFamily: _mono, fontSize: 10, letterSpacing: 2, color: statusColor),
            ),
          ],
        );
        return Row(
          children: [
            IconButton(
              tooltip: 'Back',
              onPressed: () => context.canPop() ? context.pop() : context.go('/'),
              icon: Icon(Icons.arrow_back, size: 20, color: scheme.onSurface),
            ),
            const SizedBox(width: 4),
            if (compact)
              Expanded(child: title)
            else ...[
              title,
              const SizedBox(width: 14),
              Expanded(child: Divider(height: 1, thickness: 1, color: scheme.onSurface.withValues(alpha: 0.15))),
            ],
            const SizedBox(width: 12),
            status,
          ],
        );
      },
    );
  }
}

/// Square initial badge + dossier fields read from the Appwrite user.
class _IdentityHeader extends StatelessWidget {
  const _IdentityHeader({required this.user});

  final models.User user;

  static String _date(String iso) {
    final d = DateTime.tryParse(iso)?.toLocal();
    if (d == null) return '—';
    String two(int v) => v.toString().padLeft(2, '0');
    return '${d.year}.${two(d.month)}.${two(d.day)}';
  }

  static String _ago(String iso) {
    final d = DateTime.tryParse(iso);
    if (d == null) return '—';
    final diff = DateTime.now().difference(d.toLocal());
    if (diff.inMinutes < 1) return 'NOW';
    if (diff.inHours < 1) return '${diff.inMinutes}M AGO';
    if (diff.inDays < 1) return '${diff.inHours}H AGO';
    return '${diff.inDays}D AGO';
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final subject = user.name.isNotEmpty ? user.name : user.email.split('@').first;
    final initial = subject.isEmpty ? '?' : subject[0].toUpperCase();
    final shortId = user.$id.length > 8 ? user.$id.substring(0, 8) : user.$id;

    return Wrap(
      spacing: 28,
      runSpacing: 20,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Container(
          width: 88,
          height: 88,
          alignment: Alignment.center,
          decoration: BoxDecoration(border: Border.all(color: scheme.primary.withValues(alpha: 0.8))),
          child: Text(
            initial,
            style: TextStyle(fontFamily: _mono, fontSize: 40, fontWeight: FontWeight.w300, color: scheme.primary),
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            _Field(label: 'SUBJECT', value: subject.toUpperCase(), emphasized: true),
            _Field(label: 'ID', value: '#${shortId.toUpperCase()}'),
            _Field(
              label: 'CHANNEL',
              value: user.email.isEmpty ? '—' : user.email,
              trailing: user.emailVerification ? 'VERIFIED' : 'UNVERIFIED',
              trailingActive: user.emailVerification,
            ),
            _Field(label: 'INCEPT', value: _date(user.registration)),
            _Field(label: 'ACCESSED', value: _ago(user.accessedAt)),
          ],
        ),
      ],
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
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
                fontFamily: _mono,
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
                fontFamily: _mono,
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
                  fontFamily: _mono,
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

/// `MONOCHROME MODE .......... [switch]` bound to the global B&W state.
class _MonochromeRow extends StatelessWidget {
  const _MonochromeRow();

  @override
  Widget build(BuildContext context) {
    final enabled = context.select<DesaturationProvider, bool>((p) => p.enabled);
    return _RowShell(
      label: 'MONOCHROME MODE',
      onTap: () => context.read<DesaturationProvider>().setEnabled(!enabled),
      trailing: Transform.scale(
        scale: 0.8,
        child: Switch(value: enabled, onChanged: context.read<DesaturationProvider>().setEnabled),
      ),
    );
  }
}

/// `LABEL ............................ ▷` tappable action line.
class _ActionRow extends StatelessWidget {
  const _ActionRow({required this.label, required this.onTap, this.danger = false});

  final String label;
  final VoidCallback? onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = danger ? scheme.error : scheme.onSurface;
    return _RowShell(
      label: label,
      color: color,
      onTap: onTap,
      trailing: Padding(
        padding: const EdgeInsets.only(right: 12),
        child: Text('▷', style: TextStyle(fontFamily: _mono, fontSize: 14, color: color)),
      ),
    );
  }
}

class _RowShell extends StatelessWidget {
  const _RowShell({required this.label, required this.trailing, this.onTap, this.color});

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
                  fontFamily: _mono,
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

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 64),
      child: Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 1.5))),
    );
  }
}

/// Shown when `/account` is opened without a session.
class _NoIdentity extends StatelessWidget {
  const _NoIdentity();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48),
      child: Column(
        children: [
          Text(
            'NO IDENTITY ON RECORD',
            style: TextStyle(
              fontFamily: _mono,
              fontSize: 12,
              letterSpacing: 3,
              color: scheme.onSurface.withValues(alpha: 0.5),
            ),
          ),
          const SizedBox(height: 20),
          OutlinedButton(
            onPressed: () => showMovieLoginDialog(context),
            style: OutlinedButton.styleFrom(
              shape: const RoundedRectangleBorder(),
              side: BorderSide(color: scheme.onSurface.withValues(alpha: 0.4)),
            ),
            child: Text(
              'LOGIN ▷',
              style: TextStyle(fontFamily: _mono, fontSize: 11, letterSpacing: 2, color: scheme.onSurface),
            ),
          ),
        ],
      ),
    );
  }
}

/// Blade Runner-style confirmation: hairline frame, warning header,
/// and two monospace actions. Pops `true` to terminate.
class _TerminateDialog extends StatelessWidget {
  const _TerminateDialog();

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
                    style: TextStyle(fontFamily: _mono, fontSize: 10, letterSpacing: 3, color: scheme.error),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: Divider(height: 1, thickness: 1, color: scheme.error.withValues(alpha: 0.3))),
                ],
              ),
              const SizedBox(height: 18),
              Text(
                'TERMINATE SESSION?',
                style: TextStyle(
                  fontFamily: _mono,
                  fontSize: 15,
                  letterSpacing: 3,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurface,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Your identity will be disconnected from this terminal.',
                style: TextStyle(fontFamily: _mono, fontSize: 11, height: 1.6, letterSpacing: 0.5, color: muted),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: _DialogButton(
                      label: 'ABORT',
                      color: scheme.onSurface,
                      onTap: () => Navigator.of(context).pop(false),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _DialogButton(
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

class _DialogButton extends StatelessWidget {
  const _DialogButton({required this.label, required this.color, required this.onTap});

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
        child: Text(label, style: TextStyle(fontFamily: _mono, fontSize: 11, letterSpacing: 2.5, color: color)),
      ),
    );
  }
}

/// `BUILD v1.0.4 (5)` read from the app package at runtime.
class _BuildVersion extends StatelessWidget {
  const _BuildVersion();

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.3);
    return FutureBuilder<PackageInfo>(
      future: _packageInfo,
      builder: (context, snapshot) {
        final info = snapshot.data;
        final text = info == null
            ? 'BUILD —'
            : 'BUILD v${info.version}${info.buildNumber.isEmpty ? '' : ' (${info.buildNumber})'}';
        return Align(
          alignment: Alignment.centerRight,
          child: Text(text, style: TextStyle(fontFamily: _mono, fontSize: 10, letterSpacing: 2, color: color)),
        );
      },
    );
  }
}
