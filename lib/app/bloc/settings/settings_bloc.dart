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
    on<MonochromeChanged>(_onMonochromeChanged);
  }

  static const _feedLayoutKey = 'memory_feed_layout';
  static const _monochromeKey = 'monochrome_mode';

  Future<void> _onStarted(SettingsStarted event, Emitter<SettingsState> emit) async {
    final prefs = await SharedPreferences.getInstance();
    final savedLayout = prefs.getString(_feedLayoutKey);
    final savedMono = prefs.getBool(_monochromeKey);
    emit(state.copyWith(
      feedLayout:
          savedLayout != null ? FeedLayout.values.asNameMap()[savedLayout] ?? FeedLayout.archive : null,
      monochrome: savedMono,
    ));
  }

  Future<void> _onFeedLayoutChanged(FeedLayoutChanged event, Emitter<SettingsState> emit) async {
    if (event.layout == state.feedLayout) return;
    emit(state.copyWith(feedLayout: event.layout));
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_feedLayoutKey, event.layout.name);
  }

  Future<void> _onMonochromeChanged(MonochromeChanged event, Emitter<SettingsState> emit) async {
    if (event.enabled == state.monochrome) return;
    emit(state.copyWith(monochrome: event.enabled));
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_monochromeKey, event.enabled);
  }
}
