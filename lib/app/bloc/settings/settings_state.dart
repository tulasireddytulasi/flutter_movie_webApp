part of 'settings_bloc.dart';

enum FeedLayout { timeline, archive }

class SettingsState {
  const SettingsState({this.feedLayout = FeedLayout.archive});

  final FeedLayout feedLayout;

  SettingsState copyWith({FeedLayout? feedLayout}) => SettingsState(
        feedLayout: feedLayout ?? this.feedLayout,
      );
}
