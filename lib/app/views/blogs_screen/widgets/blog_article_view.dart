import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:moviewebapp/app/models/blog_block.dart';
import 'package:moviewebapp/app/models/blog_draft.dart';
import 'package:moviewebapp/app/views/blogs_screen/widgets/blog_document_canvas.dart';
import 'package:moviewebapp/app/views/blogs_screen/widgets/blog_image_embed.dart';

class BlogArticleView extends StatefulWidget {
  const BlogArticleView({super.key, required this.article});
  final BlogDraft article;

  @override
  State<BlogArticleView> createState() => _BlogArticleViewState();
}

class _BlogArticleViewState extends State<BlogArticleView> {
  late List<BlogBlock> _blocks;
  final _recognizers = <TapGestureRecognizer>[];

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _blocks = normalizeBlogDocument(
      widget.article.document,
    ).map(BlogBlock.fromJson).toList();
  }

  void _clear() {
    for (final block in _blocks) {
      block.dispose();
    }
    for (final recognizer in _recognizers) {
      recognizer.dispose();
    }
    _recognizers.clear();
  }

  @override
  void didUpdateWidget(covariant BlogArticleView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.article != widget.article) {
      _clear();
      _load();
    }
  }

  @override
  void dispose() {
    _clear();
    super.dispose();
  }

  Future<void> _showLink(String link) => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Article link'),
      content: SelectableText(link),
      actions: [
        TextButton(
          onPressed: () {
            Clipboard.setData(ClipboardData(text: link));
            Navigator.pop(context);
          },
          child: const Text('Copy link'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final article = widget.article;
    for (final recognizer in _recognizers) {
      recognizer.dispose();
    }
    _recognizers.clear();
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                article.category.toUpperCase(),
                style: Theme.of(
                  context,
                ).textTheme.labelMedium?.copyWith(letterSpacing: 2),
              ),
              const SizedBox(height: 20),
              Text(
                article.title.isEmpty ? 'Untitled story' : article.title,
                style: const TextStyle(
                  fontFamily: 'serif',
                  fontSize: 42,
                  fontWeight: FontWeight.bold,
                  height: 1.15,
                ),
              ),
              if (article.subtitle.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: Text(
                    article.subtitle,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: Theme.of(context).hintColor,
                    ),
                  ),
                ),
              const SizedBox(height: 24),
              Wrap(
                spacing: 8,
                children: article.tags
                    .map((tag) => Chip(label: Text(tag)))
                    .toList(),
              ),
              if (article.cover != null)
                BlogArticleImage(data: {'bytes': article.cover, 'wide': true}),
              const Divider(height: 48),
              for (var i = 0; i < _blocks.length; i++)
                if (_blocks[i].image != null)
                  BlogArticleImage(data: _blocks[i].image!)
                else
                  BlogBlockFrame(
                    style: _blocks[i].style,
                    number: blogListNumber(_blocks, i),
                    child: SelectableText.rich(
                      TextSpan(
                        style: blogBodyStyle,
                        children: _blocks[i].controller!.runs.map((run) {
                          TapGestureRecognizer? recognizer;
                          if (run.attributes['link'] is String) {
                            recognizer = TapGestureRecognizer()
                              ..onTap = () =>
                                  _showLink(run.attributes['link'] as String);
                            _recognizers.add(recognizer);
                          }
                          return TextSpan(
                            text: run.text,
                            style: blogRunStyle(run.attributes, blogBodyStyle),
                            recognizer: recognizer,
                          );
                        }).toList(),
                      ),
                    ),
                  ),
              const SizedBox(height: 80),
            ],
          ),
        ),
      ),
    );
  }
}
