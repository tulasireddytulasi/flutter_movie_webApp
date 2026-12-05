import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:moviewebapp/app/core/responses/api_constants.dart';
import 'package:moviewebapp/app/providers/featured_dashboard_controller.dart';

class FeaturedDashboardScreen extends StatefulWidget {
  const FeaturedDashboardScreen({super.key, this.controller});

  final FeaturedDashboardController? controller;

  @override
  State<FeaturedDashboardScreen> createState() =>
      _FeaturedDashboardScreenState();
}

class _FeaturedDashboardScreenState extends State<FeaturedDashboardScreen> {
  late final FeaturedDashboardController controller;

  @override
  void initState() {
    super.initState();
    controller = widget.controller ?? FeaturedDashboardController();
    controller.load();
  }

  @override
  void dispose() {
    if (widget.controller == null) controller.dispose();
    super.dispose();
  }

  Future<void> _remove(FeaturedItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove featured item?'),
        content: Text(
          'Remove ${item.name} from this section? The original record will not be deleted.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) await controller.remove(item);
  }

  Future<void> _showPicker() async {
    await showDialog<void>(
      context: context,
      builder: (_) => _FeaturedPicker(controller: controller),
    );
  }

  Future<void> _leave() async {
    if (!controller.dirty) {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/');
      }
      return;
    }
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Discard unsaved order?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Stay'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Discard'),
          ),
        ],
      ),
    );
    if (discard != true || !mounted) return;
    controller.cancelOrder();
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/');
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) => PopScope(
      canPop: !controller.dirty && !controller.busy,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !controller.busy) _leave();
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Manage Dashboard'),
          leading: IconButton(
            tooltip: 'Back',
            onPressed: controller.busy ? null : _leave,
            icon: const Icon(Icons.arrow_back),
          ),
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: Column(
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: Text(
                    'Anyone can manage these lists until admin access is enabled.',
                  ),
                ),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      for (final section in FeaturedSection.values)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(section.title),
                            selected: controller.section == section,
                            onSelected:
                                controller.dirty ||
                                    controller.busy ||
                                    controller.loading
                                ? null
                                : (_) => controller.selectSection(section),
                          ),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        '${controller.section.title} (${controller.items.length}/${FeaturedDashboardController.limit})',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      FilledButton.icon(
                        onPressed:
                            controller.loading ||
                                controller.busy ||
                                controller.dirty ||
                                controller.error != null ||
                                controller.items.length >=
                                    FeaturedDashboardController.limit
                            ? null
                            : _showPicker,
                        icon: const Icon(Icons.add),
                        label: Text(
                          'Add ${controller.section.title.toLowerCase()}',
                        ),
                      ),
                      if (controller.dirty) ...[
                        OutlinedButton(
                          onPressed: controller.busy
                              ? null
                              : controller.cancelOrder,
                          child: const Text('Cancel'),
                        ),
                        FilledButton(
                          onPressed: controller.busy
                              ? null
                              : controller.saveOrder,
                          child: const Text('Save order'),
                        ),
                      ],
                    ],
                  ),
                ),
                if (controller.dirty)
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      'Save or cancel the order before changing sections or adding items.',
                    ),
                  ),
                if (controller.busy) const LinearProgressIndicator(),
                if (controller.notice != null)
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      children: [
                        Text(controller.notice!, textAlign: TextAlign.center),
                        if (controller.canRetryOrder)
                          TextButton(
                            onPressed: controller.retryOrder,
                            child: const Text('Retry saving order'),
                          ),
                      ],
                    ),
                  ),
                Expanded(child: _content()),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _content() {
    if (controller.loading) {
      return ListView.builder(
        itemCount: 5,
        itemBuilder: (_, __) => const ListTile(
          leading: SizedBox(
            width: 48,
            height: 64,
            child: ColoredBox(color: Color(0xFF353035)),
          ),
          title: LinearProgressIndicator(),
        ),
      );
    }
    if (controller.error != null) {
      return _Message(
        text: controller.error!,
        action: TextButton(
          onPressed: controller.load,
          child: const Text('Retry'),
        ),
      );
    }
    if (controller.items.isEmpty) {
      return const _Message(text: 'No featured items yet.');
    }
    return ReorderableListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      buildDefaultDragHandles: false,
      itemCount: controller.items.length,
      // ignore: deprecated_member_use
      onReorder: controller.reorder,
      itemBuilder: (context, index) {
        final item = controller.items[index];
        final enabled = !controller.busy;
        return Card(
          key: ValueKey(item.entryId),
          child: Column(
            children: [
              ListTile(
                leading: _Artwork(
                  path: item.image,
                  isMovie: controller.section.isMovies,
                ),
                title: Text(
                  item.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  '${index + 1}${item.id.isEmpty ? ' · Original record unavailable' : ''}',
                ),
                trailing: enabled
                    ? ReorderableDragStartListener(
                        index: index,
                        child: const Padding(
                          padding: EdgeInsets.all(8),
                          child: Icon(
                            Icons.drag_handle,
                            semanticLabel: 'Drag to reorder',
                          ),
                        ),
                      )
                    : null,
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  IconButton(
                    tooltip: 'Move up',
                    onPressed: enabled && index > 0
                        ? () => controller.move(index, -1)
                        : null,
                    icon: const Icon(Icons.keyboard_arrow_up),
                  ),
                  IconButton(
                    tooltip: 'Move down',
                    onPressed: enabled && index < controller.items.length - 1
                        ? () => controller.move(index, 1)
                        : null,
                    icon: const Icon(Icons.keyboard_arrow_down),
                  ),
                  IconButton(
                    tooltip: 'Remove',
                    onPressed: enabled && !controller.dirty
                        ? () => _remove(item)
                        : null,
                    icon: const Icon(Icons.delete_outline),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _FeaturedPicker extends StatefulWidget {
  const _FeaturedPicker({required this.controller});
  final FeaturedDashboardController controller;

  @override
  State<_FeaturedPicker> createState() => _FeaturedPickerState();
}

class _FeaturedPickerState extends State<_FeaturedPicker> {
  late final FeaturedPickerController picker;
  final search = TextEditingController();
  Timer? debounce;

  @override
  void initState() {
    super.initState();
    picker = FeaturedPickerController(
      FeaturedDashboardService(),
      widget.controller.section,
    );
    picker.search('');
  }

  @override
  void dispose() {
    debounce?.cancel();
    search.dispose();
    picker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Dialog(
    insetPadding: const EdgeInsets.all(12),
    child: SizedBox(
      width: 650,
      height: MediaQuery.sizeOf(context).height * 0.85,
      child: ListenableBuilder(
        listenable: Listenable.merge([picker, widget.controller]),
        builder: (context, _) {
          final controller = widget.controller;
          final selected = controller.items.map((item) => item.id).toSet();
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Add featured ${controller.section.title.toLowerCase()}',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close',
                      onPressed: controller.busy
                          ? null
                          : () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: TextField(
                  controller: search,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    labelText: 'Search by name',
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (value) {
                    debounce?.cancel();
                    picker.prepareSearch();
                    debounce = Timer(
                      const Duration(milliseconds: 350),
                      () => picker.search(value),
                    );
                  },
                ),
              ),
              if (controller.busy) const LinearProgressIndicator(),
              if (controller.notice != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(controller.notice!),
                ),
              if (controller.error != null)
                TextButton(
                  onPressed: controller.loading ? null : controller.load,
                  child: Text('${controller.error!} Retry'),
                ),
              Expanded(
                child: picker.loading && picker.items.isEmpty
                    ? ListView.builder(
                        itemCount: 5,
                        itemBuilder: (_, __) => const ListTile(
                          leading: SizedBox(
                            width: 48,
                            height: 48,
                            child: ColoredBox(color: Color(0xFF353035)),
                          ),
                          title: LinearProgressIndicator(),
                        ),
                      )
                    : picker.error != null && picker.items.isEmpty
                    ? _Message(
                        text: picker.error!,
                        action: TextButton(
                          onPressed: picker.retry,
                          child: const Text('Retry'),
                        ),
                      )
                    : picker.items.isEmpty
                    ? const _Message(text: 'No matching results.')
                    : ListView.builder(
                        itemCount: picker.items.length + 1,
                        itemBuilder: (context, index) {
                          if (index == picker.items.length) {
                            if (picker.error != null) {
                              return _Message(
                                text: picker.error!,
                                action: TextButton(
                                  onPressed: picker.retry,
                                  child: const Text('Retry'),
                                ),
                              );
                            }
                            if (picker.loading) {
                              return const Center(
                                child: CircularProgressIndicator(),
                              );
                            }
                            if (picker.cursor == null) {
                              return const SizedBox.shrink();
                            }
                            return Center(
                              child: TextButton(
                                onPressed: picker.next,
                                child: const Text('Load more'),
                              ),
                            );
                          }
                          final item = picker.items[index];
                          final added = selected.contains(item.id);
                          return ListTile(
                            leading: _Artwork(
                              path: item.image,
                              isMovie: controller.section.isMovies,
                            ),
                            title: Text(
                              item.name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: TextButton(
                              onPressed:
                                  added ||
                                      controller.busy ||
                                      controller.loading ||
                                      controller.error != null ||
                                      controller.items.length >=
                                          FeaturedDashboardController.limit
                                  ? null
                                  : () => controller.add(item),
                              child: Text(added ? 'Added' : 'Add'),
                            ),
                          );
                        },
                      ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  '${controller.items.length} of ${FeaturedDashboardController.limit} featured ${controller.section.title.toLowerCase()}',
                ),
              ),
            ],
          );
        },
      ),
    ),
  );
}

class _Artwork extends StatelessWidget {
  const _Artwork({required this.path, required this.isMovie});
  final String? path;
  final bool isMovie;

  @override
  Widget build(BuildContext context) {
    final placeholder = ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Center(
        child: Icon(isMovie ? Icons.movie_outlined : Icons.person_outline),
      ),
    );
    return SizedBox(
      width: 44,
      height: 64,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: path == null || path!.isEmpty
            ? placeholder
            : Image.network(
                '${ApiConstants.movieImageBaseUrlw500}$path',
                fit: BoxFit.cover,
                loadingBuilder: (_, child, progress) =>
                    progress == null ? child : placeholder,
                errorBuilder: (_, __, ___) => placeholder,
              ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.text, this.action});
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(text, textAlign: TextAlign.center),
          if (action != null) action!,
        ],
      ),
    ),
  );
}
