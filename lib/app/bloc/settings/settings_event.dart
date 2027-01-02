part of 'settings_bloc.dart';

sealed class SettingsEvent {
  const SettingsEvent();
}

/// Load persisted settings at app start.
final class SettingsStarted extends SettingsEvent {
  const SettingsStarted();
}

/// User picked a new Memory Feed layout.
final class FeedLayoutChanged extends SettingsEvent {
  const FeedLayoutChanged(this.layout);
  final FeedLayout layout;
}

/// User toggled monochrome (B&W) mode.
final class MonochromeChanged extends SettingsEvent {
  const MonochromeChanged(this.enabled);
  final bool enabled;
}
