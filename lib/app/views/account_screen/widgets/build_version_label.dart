import 'package:flutter/material.dart';
import 'package:moviewebapp/app/views/account_screen/widgets/account_style.dart';
import 'package:package_info_plus/package_info_plus.dart';

final Future<PackageInfo> _packageInfo = PackageInfo.fromPlatform();

/// `BUILD v1.0.4 (5)` read from the app package at runtime.
class BuildVersionLabel extends StatelessWidget {
  const BuildVersionLabel({super.key});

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
          child: Text(
            text,
            style: TextStyle(fontFamily: kAccountMonoFont, fontSize: 10, letterSpacing: 2, color: color),
          ),
        );
      },
    );
  }
}
