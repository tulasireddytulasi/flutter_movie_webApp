import 'package:appwrite/models.dart' as models;
import 'package:flutter/material.dart';
import 'package:moviewebapp/app/views/account_screen/widgets/account_style.dart';
import 'package:moviewebapp/app/views/account_screen/widgets/identity_field.dart';

/// Square initial badge + dossier fields read from the Appwrite user.
class IdentityHeader extends StatelessWidget {
  const IdentityHeader({super.key, required this.user});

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
            style: TextStyle(
              fontFamily: kAccountMonoFont,
              fontSize: 40,
              fontWeight: FontWeight.w300,
              color: scheme.primary,
            ),
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            IdentityField(label: 'SUBJECT', value: subject.toUpperCase(), emphasized: true),
            IdentityField(label: 'ID', value: '#${shortId.toUpperCase()}'),
            IdentityField(
              label: 'CHANNEL',
              value: user.email.isEmpty ? '—' : user.email,
              trailing: user.emailVerification ? 'VERIFIED' : 'UNVERIFIED',
              trailingActive: user.emailVerification,
            ),
            IdentityField(label: 'INCEPT', value: _date(user.registration)),
            IdentityField(label: 'ACCESSED', value: _ago(user.accessedAt)),
          ],
        ),
      ],
    );
  }
}
