part of 'settings_bloc.dart';

enum FeedLayout { timeline, archive }

class SettingsState {
  const SettingsState({this.feedLayout = FeedLayout.archive, this.monochrome = true});

  final FeedLayout feedLayout;

  /// Sci-fi monochrome look for manifest surfaces (actors grid, memory feed).
  final bool monochrome;

  SettingsState copyWith({FeedLayout? feedLayout, bool? monochrome}) => SettingsState(
        feedLayout: feedLayout ?? this.feedLayout,
        monochrome: monochrome ?? this.monochrome,
      );
}
