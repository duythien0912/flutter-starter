import 'package:equatable/equatable.dart';

abstract class SettingsState extends Equatable {
  const SettingsState();

  @override
  List<Object?> get props => [];
}

class SettingsInitial extends SettingsState {
  const SettingsInitial();
}

class SettingsLoading extends SettingsState {
  const SettingsLoading();
}

class SettingsLoaded extends SettingsState {
  final bool notificationsEnabled;
  final bool isProcessing;
  final bool notificationPermissionGranted;

  const SettingsLoaded({
    required this.notificationsEnabled,
    this.isProcessing = false,
    this.notificationPermissionGranted = true,
  });

  @override
  List<Object?> get props =>
      [notificationsEnabled, isProcessing, notificationPermissionGranted];

  SettingsLoaded copyWith({
    bool? notificationsEnabled,
    bool? isProcessing,
    bool? notificationPermissionGranted,
  }) {
    return SettingsLoaded(
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      isProcessing: isProcessing ?? this.isProcessing,
      notificationPermissionGranted:
          notificationPermissionGranted ?? this.notificationPermissionGranted,
    );
  }
}

/// Emitted when toggleNotification fails, so the UI can show a toast.
class SettingsToggleError extends SettingsState {
  final bool notificationsEnabled;
  final bool notificationPermissionGranted;
  final String message;

  const SettingsToggleError({
    required this.notificationsEnabled,
    this.notificationPermissionGranted = true,
    this.message = '',
  });

  @override
  List<Object?> get props =>
      [notificationsEnabled, notificationPermissionGranted, message];
}
