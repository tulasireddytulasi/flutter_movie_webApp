import 'dart:developer';

import 'package:appwrite/appwrite.dart';
import 'package:flutter/foundation.dart';
import 'package:moviewebapp/app/core/config/appwrite_config.dart';

enum FeaturedSection {
  movies('Movies'),
  actors('Actors'),
  actresses('Actresses'),
  directors('Directors');

  const FeaturedSection(this.title);
  final String title;
  bool get isMovies => this == FeaturedSection.movies;
}

class FeaturedItem {
  const FeaturedItem({
    required this.id,
    required this.name,
    this.image,
    this.entryId,
    this.position,
  });

  final String id;
  final String name;
  final String? image;
  final String? entryId;
  final int? position;
}

class FeaturedDashboardService {
  FeaturedDashboardService({TablesDB? tables})
    : _tables =
          tables ??
          TablesDB(
            Client()
              ..setEndpoint(AppwriteConfig.endpoint)
              ..setProject(AppwriteConfig.projectId),
          );

  final TablesDB _tables;
  static const _database = AppwriteConfig.databaseId;
  static const pageSize = 20;

  String _table(FeaturedSection section) => section.isMovies
      ? AppwriteConfig.featuredMoviesTableId
      : AppwriteConfig.featuredPeopleTableId;

  Future<List<FeaturedItem>> load(FeaturedSection section) async {
    final reference = section.isMovies ? 'movie' : 'person';
    final name = section.isMovies ? 'title' : 'name';
    final image = section.isMovies ? 'poster_path' : 'profile_path';
    final result = await _tables.listRows(
      databaseId: _database,
      tableId: _table(section),
      ttl: 0,
      queries: [
        if (!section.isMovies) Query.equal('section', section.name),
        Query.orderAsc('position'),
        Query.select([
          'position',
          '$reference.\$id',
          '$reference.$name',
          '$reference.$image',
        ]),
        Query.limit(100),
      ],
    );
    if (result.total > result.rows.length) {
      throw StateError(
        'This section has more than 100 entries. Remove extra entries in Appwrite.',
      );
    }
    return result.rows.map((row) {
      final value = row.data[reference];
      final data = value is Map ? value : const {};
      return FeaturedItem(
        entryId: row.$id,
        id: data[r'$id']?.toString() ?? '',
        name: data[name]?.toString() ?? 'Unavailable item',
        image: data[image]?.toString(),
        position: (row.data['position'] as num).toInt(),
      );
    }).toList();
  }

  Future<({List<FeaturedItem> items, String? nextCursor})> search(
    FeaturedSection section,
    String term, {
    String? cursor,
  }) async {
    final name = section.isMovies ? 'title' : 'name';
    final image = section.isMovies ? 'poster_path' : 'profile_path';
    final result = await _tables.listRows(
      databaseId: _database,
      tableId: section.isMovies
          ? AppwriteConfig.moviesTableId
          : AppwriteConfig.peopleTableId,
      ttl: 0,
      queries: [
        if (term.isNotEmpty) Query.contains(name, term),
        Query.select([name, image]),
        Query.limit(pageSize),
        if (cursor != null) Query.cursorAfter(cursor),
      ],
    );
    return (
      items: result.rows
          .map(
            (row) => FeaturedItem(
              id: row.$id,
              name: row.data[name]?.toString() ?? 'Unnamed item',
              image: row.data[image]?.toString(),
            ),
          )
          .toList(),
      nextCursor: result.rows.length == pageSize ? result.rows.last.$id : null,
    );
  }

  Future<void> add(
    FeaturedSection section,
    FeaturedItem item,
    int position,
  ) async {
    await _tables.createRow(
      databaseId: _database,
      tableId: _table(section),
      rowId: ID.unique(),
      data: {
        if (section.isMovies) 'movie': item.id else 'person': item.id,
        if (!section.isMovies) 'section': section.name,
        'position': position,
      },
    );
  }

  Future<void> remove(FeaturedSection section, FeaturedItem item) async {
    await _tables.deleteRow(
      databaseId: _database,
      tableId: _table(section),
      rowId: item.entryId!,
    );
  }

  Future<void> saveOrder(
    FeaturedSection section,
    List<FeaturedItem> items,
  ) async {
    for (var index = 0; index < items.length; index++) {
      await _tables.updateRow(
        databaseId: _database,
        tableId: _table(section),
        rowId: items[index].entryId!,
        data: {'position': index + 1},
      );
    }
  }
}

class FeaturedDashboardController extends ChangeNotifier {
  FeaturedDashboardController({FeaturedDashboardService? service})
    : _service = service ?? FeaturedDashboardService();

  static const limit = 19;
  final FeaturedDashboardService _service;
  FeaturedSection section = FeaturedSection.movies;
  List<FeaturedItem> items = [];
  List<FeaturedItem> _savedItems = [];
  List<FeaturedItem>? _failedOrder;
  bool loading = false;
  bool busy = false;
  bool dirty = false;
  String? error;
  String? notice;
  bool _disposed = false;

  bool get canRetryOrder {
    final failed = _failedOrder;
    if (failed == null || dirty || busy || loading || error != null) {
      return false;
    }
    final currentIds = items.map((item) => item.entryId).toSet();
    return currentIds.length == items.length &&
        failed.length == items.length &&
        failed.every((item) => currentIds.contains(item.entryId));
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> selectSection(FeaturedSection next) async {
    if (busy || loading || dirty || section == next) return;
    section = next;
    notice = null;
    _failedOrder = null;
    await load();
  }

  Future<void> load() async {
    if (loading || busy) return;
    loading = true;
    error = null;
    _notify();
    try {
      items = await _service.load(section);
      _savedItems = List.of(items);
      dirty = false;
    } catch (e, stack) {
      log('Failed to load featured items', error: e, stackTrace: stack);
      error = e is StateError
          ? e.message.toString()
          : 'Unable to load this section. Please retry.';
    } finally {
      loading = false;
      _notify();
    }
  }

  void reorder(int oldIndex, int newIndex) {
    if (busy || loading) return;
    if (newIndex > oldIndex) newIndex--;
    final updated = List<FeaturedItem>.of(items);
    final item = updated.removeAt(oldIndex);
    updated.insert(newIndex, item);
    items = updated;
    dirty = !listEquals(items, _savedItems);
    _failedOrder = null;
    notice = null;
    _notify();
  }

  void move(int index, int delta) {
    final target = index + delta;
    if (target < 0 || target >= items.length) return;
    reorder(index, delta > 0 ? target + 1 : target);
  }

  void cancelOrder() {
    items = List.of(_savedItems);
    dirty = false;
    _notify();
  }

  Future<void> saveOrder() async {
    if (busy || !dirty) return;
    busy = true;
    error = null;
    notice = null;
    _notify();
    try {
      await _service.saveOrder(section, items);
      _failedOrder = null;
      notice = 'Order saved.';
    } catch (e, stack) {
      log('Failed to save featured order', error: e, stackTrace: stack);
      _failedOrder = List.of(items);
      notice =
          'Could not save the full order. Some changes may have been saved; review the refreshed list and retry.';
    } finally {
      busy = false;
      await load();
    }
  }

  Future<void> retryOrder() async {
    if (!canRetryOrder) return;
    final byId = {for (final item in items) item.entryId: item};
    items = _failedOrder!.map((item) => byId[item.entryId]!).toList();
    dirty = true;
    await saveOrder();
  }

  Future<bool> add(FeaturedItem item) async {
    if (busy || dirty || loading) return false;
    busy = true;
    _failedOrder = null;
    error = null;
    notice = null;
    _notify();
    try {
      final current = await _service.load(section);
      if (current.length >= limit) {
        throw StateError('This section already has 19 items.');
      }
      if (current.any((entry) => entry.id == item.id)) {
        throw StateError('This item is already in the section.');
      }
      final position =
          current.fold<int>(
            0,
            (max, entry) => entry.position! > max ? entry.position! : max,
          ) +
          1;
      await _service.add(section, item, position);
      notice = '${item.name} added.';
      return true;
    } catch (e, stack) {
      log('Failed to add featured item', error: e, stackTrace: stack);
      notice = e is StateError
          ? e.message.toString()
          : 'Could not add ${item.name}. Please retry.';
      return false;
    } finally {
      busy = false;
      await load();
    }
  }

  Future<void> remove(FeaturedItem item) async {
    if (busy || dirty || loading) return;
    busy = true;
    _failedOrder = null;
    notice = null;
    _notify();
    try {
      await _service.remove(section, item);
      notice = '${item.name} removed from this section.';
    } catch (e, stack) {
      log('Failed to remove featured item', error: e, stackTrace: stack);
      notice = 'Could not remove ${item.name}. Please retry.';
    } finally {
      busy = false;
      await load();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

class FeaturedPickerController extends ChangeNotifier {
  FeaturedPickerController(this.service, this.section);
  final FeaturedDashboardService service;
  final FeaturedSection section;
  List<FeaturedItem> items = [];
  String term = '';
  String? cursor;
  bool loading = false;
  String? error;
  int _revision = 0;
  bool _disposed = false;

  void prepareSearch() {
    _revision++;
    items = [];
    cursor = null;
    error = null;
    loading = true;
    notifyListeners();
  }

  Future<void> search(String value) async {
    term = value.trim();
    items = [];
    cursor = null;
    await _fetch(reset: true);
  }

  Future<void> next() async {
    if (loading || cursor == null) return;
    await _fetch();
  }

  Future<void> retry() => _fetch(reset: items.isEmpty);

  Future<void> _fetch({bool reset = false}) async {
    final revision = ++_revision;
    loading = true;
    error = null;
    notifyListeners();
    try {
      final result = await service.search(
        section,
        term,
        cursor: reset ? null : cursor,
      );
      if (_disposed || revision != _revision) return;
      items = reset ? result.items : [...items, ...result.items];
      cursor = result.nextCursor;
    } catch (e, stack) {
      log('Failed to search featured candidates', error: e, stackTrace: stack);
      if (!_disposed && revision == _revision) {
        error = 'Unable to load results. Please retry.';
      }
    } finally {
      if (!_disposed && revision == _revision) {
        loading = false;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _revision++;
    super.dispose();
  }
}
