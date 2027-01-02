import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'settings_event.dart';
part 'settings_state.dart';

/// App-level user settings (Memory Feed layout today; room for more later),
/// persisted locally per device.
class SettingsBloc extends Bloc<SettingsEvent, SettingsState> {
  SettingsBloc() : super(const SettingsState()) {
    on<SettingsStarted>(_onStarted);
    on<FeedLayoutChanged>(_onFeedLayoutChanged);
  }

  static const _feedLayoutKey = 'memory_feed_layout';

  Future<void> _onStarted(SettingsStarted event, Emitter<SettingsState> emit) async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_feedLayoutKey);
    if (saved != null) {
      emit(state.copyWith(feedLayout: FeedLayout.values.asNameMap()[saved] ?? FeedLayout.archive));
    }
  }

  Future<void> _onFeedLayoutChanged(FeedLayoutChanged event, Emitter<SettingsState> emit) async {
    if (event.layout == state.feedLayout) return;
    emit(state.copyWith(feedLayout: event.layout));
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_feedLayoutKey, event.layout.name);
  }
}
