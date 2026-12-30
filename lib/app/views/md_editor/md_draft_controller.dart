import 'dart:async';
import 'dart:developer' as developer;

import 'md_blog_details.dart';
import 'md_draft_repository.dart';
import 'md_publish_repository.dart';

final class MdDraftState {
  const MdDraftState({
    required this.userId,
    required this.canSave,
    required this.draftId,
    required this.drafts,
    required this.hasMore,
    required this.loadingList,
    required this.busy,
    required this.saving,
    required this.dirty,
    required this.error,
    required this.saveError,
    required this.publishing,
    required this.publicationMessage,
  });

  final String? userId;
  final bool canSave;
  final String? draftId;
  final List<MdDraftSummary> drafts;
  final bool hasMore;
  final bool loadingList;
  final bool busy;
  final bool saving;
  final bool dirty;
  final String? error;
  final bool saveError;
  final bool publishing;
  final String? publicationMessage;
}

final class MdDraftController {
  MdDraftController({
    required MdDraftRepository repository,
    required String? userId,
    required void Function(MdDraft draft) onOpen,
    MdPublishRepository? publisher,
    bool canSave = true,
  }) : _repository = repository,
       _publisher = publisher,
       _userId = userId,
       _ownerId = userId,
       _canSave = canSave,
       _onOpen = onOpen {
    if (userId != null && canSave) unawaited(refresh());
  }

  final MdDraftRepository _repository;
  final MdPublishRepository? _publisher;
  final void Function(MdDraft draft) _onOpen;
  final _states = StreamController<MdDraftState>.broadcast();
  String? _userId;
  bool _canSave;
  String? _ownerId;
  String? _draftId;
  int _revision = 0;
  String _markdown = '';
  MdBlogDetails _details = const MdBlogDetails();
  int _editVersion = 0;
  bool _dirty = false;
  bool _saving = false;
  bool _busy = false;
  bool _publishing = false;
  bool _loadingList = false;
  bool _closed = false;
  String? _saveError;
  String? _listError;
  String? _publishError;
  String? _publicationMessage;
  String? _cursor;
  List<MdDraftSummary> _drafts = const [];
  Future<bool>? _saveOperation;
  MdDraft? _pendingDraft;
  int? _pendingVersion;
  int _listGeneration = 0;
  bool _refreshPending = false;

  Stream<MdDraftState> get stream => _states.stream;
  MdDraftState get state => MdDraftState(
    userId: _userId,
    canSave: _userId != null && _canSave,
    draftId: _draftId,
    drafts: List.unmodifiable(_drafts),
    hasMore: _cursor != null,
    loadingList: _loadingList,
    busy: _busy,
    saving: _saving,
    dirty: _dirty,
    error: _saveError ?? _publishError ?? _listError,
    saveError: _saveError != null,
    publishing: _publishing,
    publicationMessage: _publicationMessage,
  );

  void _emit() {
    if (!_closed) _states.add(state);
  }

  void setUser(String? userId, {bool canSave = true}) {
    if (_userId == userId && _canSave == canSave) return;
    _userId = userId;
    _canSave = canSave;
    if (userId != null &&
        !_dirty &&
        _draftId == null &&
        _markdown.isEmpty &&
        _details.category.isEmpty &&
        _details.title.isEmpty &&
        _details.coverUrl.isEmpty &&
        _details.summary.isEmpty) {
      _ownerId = userId;
    }
    _listGeneration++;
    _drafts = const [];
    _cursor = null;
    _loadingList = false;
    _refreshPending = false;
    _listError = null;
    _publishError = null;
    _publicationMessage = null;
    if (_dirty && _ownerId != null && _ownerId != userId) {
      _saveError = 'Sign in to the original account to save these changes.';
    } else {
      _saveError = null;
      if (_dirty && userId != null) {
        _ownerId ??= userId;
      }
    }
    _emit();
    if (userId != null && canSave) unawaited(refresh());
  }

  void update(String markdown, MdBlogDetails details) {
    if (_closed) return;
    if (_markdown == markdown &&
        _details.category == details.category &&
        _details.title == details.title &&
        _details.coverUrl == details.coverUrl &&
        _details.summary == details.summary) {
      return;
    }
    _markdown = markdown;
    _details = details;
    _editVersion++;
    _dirty = true;
    _publishError = null;
    _publicationMessage = null;
    _ownerId ??= _userId;
    if (_ownerId != null && _ownerId != _userId) {
      _saveError = 'Sign in to the original account to save these changes.';
    } else {
      _saveError = null;
    }
    _emit();
  }

  Future<bool> flush() async {
    final existing = _saveOperation;
    if (existing != null) {
      if (!await existing) return false;
      return _dirty ? flush() : true;
    }
    final operation = _saveChanges();
    _saveOperation = operation;
    try {
      return await operation;
    } finally {
      _saveOperation = null;
    }
  }

  Future<bool> _saveChanges() async {
    if (!_dirty) return true;
    final owner = _ownerId ?? _userId;
    if (owner == null || owner != _userId) {
      _saveError = owner == null
          ? 'Sign in to save this draft.'
          : 'Sign in to the original account to save these changes.';
      _emit();
      return false;
    }
    if (!_canSave) {
      _saveError = 'Verify your email or phone to save drafts.';
      _emit();
      return false;
    }
    _ownerId = owner;
    _draftId ??= _repository.newId();
    final targetVersion = _editVersion;
    final targetMarkdown = _markdown;
    final targetDetails = _details;
    _saving = true;
    _emit();
    try {
      while (_dirty && _userId == owner && _canSave && !_closed) {
        _pendingVersion ??= targetVersion;
        _pendingDraft ??= MdDraft(
          id: _draftId!,
          ownerId: owner,
          revision: _revision,
          markdown: targetMarkdown,
          details: targetDetails,
        );
        final saved = await _repository.save(_pendingDraft!);
        _revision = saved.revision;
        final savedTarget = _pendingVersion == targetVersion;
        _dirty = _pendingVersion != _editVersion;
        _pendingDraft = null;
        _pendingVersion = null;
        if (savedTarget) break;
      }
      if (_dirty && _userId != owner) {
        _saveError = 'Sign in to the original account to save these changes.';
      } else if (_dirty && !_canSave) {
        _saveError = 'Verify your email or phone to save drafts.';
      } else {
        _saveError = null;
        if (!_closed) unawaited(refresh());
      }
      return !_dirty;
    } catch (error, stack) {
      if (error is MdDraftValidationException) {
        _pendingDraft = null;
        _pendingVersion = null;
      }
      developer.log(
        'Could not save blog draft',
        error: error,
        stackTrace: stack,
      );
      _saveError = 'Could not save draft: $error';
      return false;
    } finally {
      _saving = false;
      _emit();
    }
  }

  Future<void> refresh() => _loadPage(reset: true);

  Future<void> loadMore() => _loadPage(reset: false);

  Future<void> publish() async {
    final publisher = _publisher;
    if (_busy || _closed || publisher == null) return;
    _busy = true;
    _publishing = true;
    _publishError = null;
    _publicationMessage = null;
    _emit();
    try {
      if (!await flush() || _closed) return;
      final owner = _userId;
      final draftId = _draftId;
      if (owner == null || owner != _ownerId || !_canSave) {
        _publishError = 'Sign in to the verified original account to publish.';
        return;
      }
      if (draftId == null || _revision < 1) {
        _publishError = 'Save a draft before publishing.';
        return;
      }
      final version = _editVersion;
      final publication = await publisher.publish(
        draftId: draftId,
        revision: _revision,
      );
      if (_closed) return;
      if (_userId != owner || !_canSave) {
        _publishError =
            'The account changed while publishing. '
            'Check the original account for the result.';
      } else if (_editVersion != version) {
        _publicationMessage =
            'Published revision ${publication.revision}; newer edits are not published.';
      } else {
        _publicationMessage = publication.alreadyPublished
            ? 'Revision ${publication.revision} was already published.'
            : 'Published revision ${publication.revision}.';
      }
    } catch (error, stack) {
      developer.log('Could not publish blog', error: error, stackTrace: stack);
      _publishError = 'Could not publish: $error';
    } finally {
      _busy = false;
      _publishing = false;
      _emit();
    }
  }

  bool beginExit() {
    if (_busy || _saving || _closed) return false;
    _busy = true;
    _emit();
    return true;
  }

  void endExit() {
    _busy = false;
    _emit();
  }

  Future<void> _loadPage({required bool reset}) async {
    final owner = _userId;
    if (owner == null || !_canSave || (!reset && _cursor == null)) return;
    if (_loadingList) {
      if (reset) _refreshPending = true;
      return;
    }
    final generation = ++_listGeneration;
    _loadingList = true;
    _emit();
    try {
      final page = await _repository.list(owner, after: reset ? null : _cursor);
      if (_closed || generation != _listGeneration || owner != _userId) return;
      _drafts = reset ? page.drafts : [..._drafts, ...page.drafts];
      _cursor = page.nextCursor;
      _listError = null;
    } catch (error, stack) {
      developer.log(
        'Could not load blog drafts',
        error: error,
        stackTrace: stack,
      );
      if (generation == _listGeneration && !_closed) {
        _listError = 'Could not load drafts: $error';
      }
    } finally {
      if (generation == _listGeneration && !_closed) {
        _loadingList = false;
        _emit();
        if (_refreshPending) {
          _refreshPending = false;
          unawaited(refresh());
        }
      }
    }
  }

  Future<void> open(String? id, {bool discardChanges = false}) async {
    if (_busy || _saving || _closed) return;
    _busy = true;
    _emit();
    try {
      if (_dirty && !discardChanges) {
        _saveError =
            'Save or discard your changes before opening another draft.';
        return;
      }
      final owner = _userId;
      if (owner == null) {
        _saveError = 'Sign in to open drafts.';
        return;
      }
      if (!_canSave) {
        _saveError = 'Verify your email or phone to open drafts.';
        return;
      }
      final openingVersion = _editVersion;
      final draft = id == null
          ? MdDraft(
              id: '',
              ownerId: owner,
              revision: 0,
              markdown: '',
              details: const MdBlogDetails(),
            )
          : await _repository.read(id);
      if (_closed || _userId != owner || !_canSave) return;
      if (_editVersion != openingVersion) {
        _saveError = 'Draft not opened because the current document changed.';
        return;
      }
      if (draft.ownerId != owner) {
        throw StateError('This draft belongs to another account.');
      }
      _draftId = id;
      _ownerId = owner;
      _revision = draft.revision;
      _markdown = draft.markdown;
      _details = draft.details;
      _dirty = false;
      _pendingDraft = null;
      _pendingVersion = null;
      _saveError = null;
      _publishError = null;
      _publicationMessage = null;
      _onOpen(draft);
    } catch (error, stack) {
      developer.log(
        'Could not open blog draft',
        error: error,
        stackTrace: stack,
      );
      _saveError = 'Could not open draft: $error';
    } finally {
      _busy = false;
      _emit();
    }
  }

  Future<void> close() async {
    _closed = true;
    await _states.close();
  }
}
