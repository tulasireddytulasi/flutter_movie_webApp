import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:moviewebapp/app/views/blogs_screen/widgets/blog_document_canvas.dart';
import 'package:moviewebapp/app/views/blogs_screen/widgets/blog_formatting_bar.dart';
import 'package:image_picker/image_picker.dart';
import 'package:go_router/go_router.dart';
import 'package:moviewebapp/app/providers/blog_editor_provider.dart';
import 'package:moviewebapp/app/views/blogs_screen/widgets/blog_article_view.dart';
import 'package:moviewebapp/app/views/blogs_screen/widgets/blog_image_embed.dart';
import 'package:shared_preferences/shared_preferences.dart';

class CreateBlogScreen extends StatefulWidget {
  const CreateBlogScreen({super.key});

  @override
  State<CreateBlogScreen> createState() => _CreateBlogScreenState();
}

class _CreateBlogScreenState extends State<CreateBlogScreen>
    with WidgetsBindingObserver {
  BlogEditorProvider? _draft;
  final _tag = TextEditingController();
  bool _preview = false;
  bool _busy = false;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  Future<void> _load() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      if (!mounted) return;
      final draft = BlogEditorProvider(preferences)..initialize();
      setState(() => _draft = draft);
    } catch (_) {
      if (mounted) {
        setState(
          () => _loadError =
              'Local storage could not be opened. Please try again.',
        );
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _draft?.save();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _draft?.dispose();
    _tag.dispose();
    super.dispose();
  }

  void _notice(String message) {
    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _leave() async {
    final draft = _draft;
    if (draft != null && draft.canEdit && !await draft.save()) {
      _notice(
        draft.message ?? 'Draft could not be saved. Stay here and retry.',
      );
      return;
    }
    if (!mounted) return;
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      context.go('/blogs');
    }
  }

  Future<void> _pickImage({
    bool cover = false,
    ImageSource source = ImageSource.gallery,
  }) async {
    final draft = _draft!;
    setState(() => _busy = true);
    try {
      final file = await ImagePicker().pickImage(
        source: source,
        maxWidth: 1800,
        maxHeight: 1800,
        imageQuality: 78,
      );
      if (file == null || !mounted) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      if (bytes.length > 2 * 1024 * 1024) {
        _notice('Choose an image smaller than 2 MB for local drafts.');
        return;
      }
      final encoded = base64Encode(bytes);
      if (cover) {
        draft.setCover(encoded);
      } else {
        final data = await _imageOptions({
          'bytes': encoded,
          'caption': '',
          'wide': false,
          'alignment': 'center',
        });
        if (data == null || !mounted) return;
        draft.insertImage(data);
      }
    } catch (_) {
      _notice(
        'Could not open this image. Check photo/camera permissions and try again.',
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<Map<String, dynamic>?> _imageOptions(
    Map<String, dynamic> image,
  ) async {
    final caption = TextEditingController(
      text: image['caption'] as String? ?? '',
    );
    var wide = image['wide'] == true;
    var alignment = image['alignment'] as String? ?? 'center';
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: const Text('Image presentation'),
          scrollable: true,
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: caption,
                  maxLength: 200,
                  decoration: const InputDecoration(
                    labelText: 'Caption (optional)',
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Full canvas width'),
                  value: wide,
                  onChanged: (value) => update(() => wide = value),
                ),
                DropdownButtonFormField<String>(
                  initialValue: alignment,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Alignment'),
                  items: ['left', 'center', 'right']
                      .map(
                        (value) =>
                            DropdownMenuItem(value: value, child: Text(value)),
                      )
                      .toList(),
                  onChanged: (value) => update(() => alignment = value!),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, {
                ...image,
                'caption': caption.text.trim(),
                'wide': wide,
                'alignment': alignment,
              }),
              child: const Text('Apply'),
            ),
          ],
        ),
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 200));
    caption.dispose();
    return result;
  }

  Future<void> _editImage(String id, Map<String, dynamic> image) async {
    final data = await _imageOptions(image);
    if (data == null || !mounted) return;
    _draft!.updateImage(id, data);
  }

  Future<void> _insertLink() async {
    final block = _draft!.activeBlock;
    final controller = block?.controller;
    if (controller == null || !controller.selection.isValid) {
      _notice('Place the cursor in a paragraph or select some text first.');
      return;
    }
    final selection = controller.selection;
    final input = TextEditingController(
      text: controller.selectedStyle['link'] as String? ?? '',
    );
    String? error;
    final link = await showDialog<String>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: const Text('Insert hyperlink'),
          content: TextField(
            controller: input,
            keyboardType: TextInputType.url,
            decoration: InputDecoration(
              labelText: 'https://…',
              errorText: error,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final value = input.text.trim();
                final uri = Uri.tryParse(value);
                if (uri == null ||
                    !['https', 'http'].contains(uri.scheme) ||
                    uri.host.isEmpty) {
                  update(() => error = 'Enter a valid http or https address.');
                  return;
                }
                Navigator.pop(context, value);
              },
              child: const Text('Apply'),
            ),
          ],
        ),
      ),
    );
    if (link != null && mounted) {
      if (selection.isCollapsed) {
        final next = controller.text.replaceRange(
          selection.start,
          selection.end,
          link,
        );
        controller.value = TextEditingValue(
          text: next,
          selection: TextSelection(
            baseOffset: selection.start,
            extentOffset: selection.start + link.length,
          ),
        );
      } else {
        controller.selection = selection;
      }
      controller.format('link', link);
      block!.focus.requestFocus();
    }
    await Future<void>.delayed(const Duration(milliseconds: 200));
    input.dispose();
  }

  Future<void> _publish() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Publish on this device?'),
        content: const Text(
          'Your article will be saved to your local library. It will not be uploaded or publicly available. You can continue editing this draft afterward.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep writing'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Publish locally'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    final success = await _draft!.publish();
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (success) {
        _preview = true;
      }
    });
    _notice(
      success
          ? 'Published to your local library.'
          : _draft!.message ?? 'Publishing failed. Please retry.',
    );
  }

  Future<void> _library() async {
    try {
      final articles = _draft!.publishedArticles;
      await showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        builder: (context) => SafeArea(
          child: articles.isEmpty
              ? const Center(child: Text('No locally published articles yet.'))
              : ListView(
                  children: [
                    const ListTile(
                      title: Text('Local library'),
                      subtitle: Text('Available on this device only'),
                    ),
                    ...articles.map(
                      (article) => ListTile(
                        title: Text(article.title),
                        subtitle: Text(article.category),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => Scaffold(
                              appBar: AppBar(
                                title: const Text('Local article'),
                              ),
                              body: BlogArticleView(article: article),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      );
    } catch (_) {
      _notice(
        'The local library could not be read. No saved articles were changed.',
      );
    }
  }

  Widget _metadata(BlogEditorProvider draft) => LayoutBuilder(
    builder: (context, constraints) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(height: 48),
        Text(
          'STORY SETTINGS',
          style: Theme.of(
            context,
          ).textTheme.labelSmall?.copyWith(letterSpacing: 2),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            OutlinedButton.icon(
              onPressed: _busy ? null : () => _pickImage(cover: true),
              icon: const Icon(Icons.add_photo_alternate_outlined),
              label: Text(
                draft.cover == null ? 'Add cover image' : 'Change cover',
              ),
            ),
            if (draft.cover != null)
              TextButton(
                onPressed: () => draft.setCover(null),
                child: const Text('Remove cover'),
              ),
            SizedBox(
              width: constraints.maxWidth < 600 ? constraints.maxWidth : 240,
              child: DropdownButtonFormField<String>(
                initialValue: draft.category,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Category'),
                items: ['Movies', 'Reviews', 'Culture', 'Behind the scenes']
                    .map(
                      (value) => DropdownMenuItem(
                        value: value,
                        child: Text(
                          value,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (value) => draft.setCategory(value!),
              ),
            ),
          ],
        ),
        if (draft.cover != null)
          BlogArticleImage(
            data: {'bytes': draft.cover, 'wide': true},
            aspectRatio: 16 / 9,
          ),
        const SizedBox(height: 20),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: draft.tags
              .map(
                (tag) => InputChip(
                  label: Text(tag),
                  onDeleted: () => draft.removeTag(tag),
                ),
              )
              .toList(),
        ),
        SizedBox(
          width: constraints.maxWidth < 400 ? constraints.maxWidth : 400,
          child: TextField(
            controller: _tag,
            maxLength: 30,
            enabled: draft.tags.length < 5,
            decoration: InputDecoration(
              labelText: 'Topics (${draft.tags.length}/5)',
              hintText: 'Add a topic and press Enter',
              suffixIcon: IconButton(
                tooltip: 'Add topic',
                onPressed: () => _addTag(draft),
                icon: const Icon(Icons.add),
              ),
            ),
            onSubmitted: (_) => _addTag(draft),
          ),
        ),
      ],
    ),
  );

  void _addTag(BlogEditorProvider draft) {
    if (draft.addTag(_tag.text)) {
      _tag.clear();
    } else {
      _notice('Use up to 5 unique topics, each 1–30 characters.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final draft = _draft;
    final compact = MediaQuery.sizeOf(context).width < 600;
    if (draft == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Write a story')),
        body: Center(
          child: _loadError == null
              ? const CircularProgressIndicator()
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_loadError!),
                    TextButton(onPressed: _load, child: const Text('Retry')),
                  ],
                ),
        ),
      );
    }
    return ListenableBuilder(
      listenable: draft,
      builder: (context, _) {
        final failedRestore =
            draft.status == DraftSaveStatus.error &&
            draft.message!.contains('restored');
        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, result) {
            if (!didPop) _leave();
          },
          child: Scaffold(
            resizeToAvoidBottomInset: true,
            appBar: AppBar(
              leading: IconButton(
                tooltip: 'Save and close',
                onPressed: _busy ? null : _leave,
                icon: const Icon(Icons.arrow_back),
              ),
              title: Text(
                switch (draft.status) {
                  DraftSaveStatus.loading => 'Restoring draft…',
                  DraftSaveStatus.saved => 'Draft Saved',
                  DraftSaveStatus.saving => 'Saving…',
                  DraftSaveStatus.unsaved => 'Unsaved changes',
                  DraftSaveStatus.error => 'Save failed',
                },
                style: Theme.of(context).textTheme.labelMedium,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              titleSpacing: 0,
              leadingWidth: 48,
              actions: [
                IconButton(
                  tooltip: 'Local library',
                  onPressed: _library,
                  icon: const Icon(Icons.library_books_outlined),
                ),
                IconButton(
                  tooltip: _preview ? 'Continue editing' : 'Preview article',
                  onPressed: failedRestore
                      ? null
                      : () {
                          FocusManager.instance.primaryFocus?.unfocus();
                          setState(() => _preview = !_preview);
                        },
                  icon: Icon(
                    _preview ? Icons.edit_outlined : Icons.visibility_outlined,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: FilledButton(
                    onPressed: _busy || failedRestore ? null : _publish,
                    child: Text(_busy ? 'Working…' : 'Publish'),
                  ),
                ),
              ],
            ),
            body: failedRestore
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(draft.message!),
                    ),
                  )
                : Column(
                    children: [
                      if (draft.status == DraftSaveStatus.error)
                        MaterialBanner(
                          content: Text(draft.message!),
                          actions: [
                            TextButton(
                              onPressed: draft.save,
                              child: const Text('Retry save'),
                            ),
                          ],
                        ),
                      Expanded(
                        child: _preview
                            ? BlogArticleView(
                                key: ValueKey(draft.snapshot().updatedAt),
                                article: draft.snapshot(),
                              )
                            : SingleChildScrollView(
                                padding: EdgeInsets.fromLTRB(
                                  compact ? 16 : 24,
                                  compact ? 24 : 40,
                                  compact ? 16 : 24,
                                  40,
                                ),
                                child: Center(
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      maxWidth: 800,
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'YOUR NEXT GREAT STORY',
                                          style: Theme.of(context)
                                              .textTheme
                                              .labelSmall
                                              ?.copyWith(
                                                letterSpacing: 3,
                                                color: Theme.of(
                                                  context,
                                                ).hintColor,
                                              ),
                                        ),
                                        const SizedBox(height: 24),
                                        TextField(
                                          controller: draft.title,
                                          maxLines: null,
                                          maxLength: 180,
                                          style: TextStyle(
                                            fontFamily: 'serif',
                                            fontSize: compact ? 32 : 42,
                                            fontWeight: FontWeight.w600,
                                            height: 1.2,
                                          ),
                                          decoration: const InputDecoration(
                                            hintText: 'Title',
                                            filled: false,
                                            contentPadding:
                                                EdgeInsets.symmetric(
                                                  vertical: 12,
                                                ),
                                            border: InputBorder.none,
                                            enabledBorder: InputBorder.none,
                                            focusedBorder: InputBorder.none,
                                            counterText: '',
                                          ),
                                        ),
                                        TextField(
                                          controller: draft.subtitle,
                                          maxLines: null,
                                          maxLength: 300,
                                          style: Theme.of(context)
                                              .textTheme
                                              .headlineSmall
                                              ?.copyWith(
                                                color: Theme.of(
                                                  context,
                                                ).hintColor,
                                              ),
                                          decoration: const InputDecoration(
                                            hintText: 'Add a subtitle…',
                                            filled: false,
                                            contentPadding:
                                                EdgeInsets.symmetric(
                                                  vertical: 8,
                                                ),
                                            border: InputBorder.none,
                                            enabledBorder: InputBorder.none,
                                            focusedBorder: InputBorder.none,
                                            counterText: '',
                                          ),
                                        ),
                                        const SizedBox(height: 32),
                                        ConstrainedBox(
                                          constraints: const BoxConstraints(
                                            minHeight: 320,
                                          ),
                                          child: BlogDocumentCanvas(
                                            draft: draft,
                                            onEditImage: _editImage,
                                          ),
                                        ),
                                        _metadata(draft),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                      ),
                      if (!_preview) _toolbar(draft),
                      if (MediaQuery.viewInsetsOf(context).bottom == 0)
                        SafeArea(
                          top: false,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: 8,
                            ),
                            child: SizedBox(
                              width: double.infinity,
                              child: Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                spacing: 16,
                                runSpacing: 4,
                                children: [
                                  Text(
                                    '${draft.wordCount} words · ${draft.readMinutes} min read',
                                    style: Theme.of(
                                      context,
                                    ).textTheme.bodySmall,
                                  ),
                                  Text(
                                    _preview
                                        ? 'Reader preview'
                                        : 'Only on this device',
                                    style: Theme.of(
                                      context,
                                    ).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
          ),
        );
      },
    );
  }

  Widget _toolbar(BlogEditorProvider draft) => BlogFormattingBar(
    draft: draft,
    onLink: _insertLink,
    onImage: () async {
      if (_busy) return;
      final source = await showModalBottomSheet<ImageSource>(
        context: context,
        showDragHandle: true,
        builder: (context) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: const Text('Photo library'),
                onTap: () => Navigator.pop(context, ImageSource.gallery),
              ),
              if (!kIsWeb &&
                  (defaultTargetPlatform == TargetPlatform.android ||
                      defaultTargetPlatform == TargetPlatform.iOS))
                ListTile(
                  leading: const Icon(Icons.camera_alt_outlined),
                  title: const Text('Camera'),
                  onTap: () => Navigator.pop(context, ImageSource.camera),
                ),
            ],
          ),
        ),
      );
      if (source != null && mounted) await _pickImage(source: source);
    },
  );
}
