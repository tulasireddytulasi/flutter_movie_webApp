import 'package:flutter/material.dart';

import 'app/views/md_editor/md_editor.dart';

void main() => runApp(const MarkdownEditorApp());

class MarkdownEditorApp extends StatelessWidget {
  const MarkdownEditorApp({super.key});

  @override
  Widget build(BuildContext context) {
    ThemeData theme(Brightness brightness) {
      final scheme = ColorScheme.fromSeed(
        seedColor: const Color(0xFF526780),
        brightness: brightness,
      );
      return ThemeData(colorScheme: scheme, useMaterial3: true);
    }

    return MaterialApp(
      title: 'Markdown Studio',
      debugShowCheckedModeBanner: false,
      theme: theme(Brightness.light),
      darkTheme: theme(Brightness.dark),
      themeMode: ThemeMode.system,
      home: const MdEditor(),
    );
  }
}
