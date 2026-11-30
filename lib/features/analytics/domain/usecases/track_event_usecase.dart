import '../constants/analytics_events.dart';
import '../repositories/analytics_repository.dart';

class TrackEventParams {
  const TrackEventParams({
    required this.eventName,
    this.attributes,
  });

  final String eventName;
  final Map<String, dynamic>? attributes;
}

class TrackEventUseCase {
  TrackEventUseCase({
    required AnalyticsRepository repository,
    String? Function()? screenName,
  })  : _repository = repository,
        _screenName = screenName;

  final AnalyticsRepository _repository;

  // screen_name is a baseline property: every event carries the screen it
  // fired on, unless the event names one itself.
  final String? Function()? _screenName;

  // Background events belong to no screen.
  static const Set<String> _systemEvents = {
    AnalyticsEvents.notificationPermissionResult,
    AnalyticsEvents.notificationTokenRegisterFail,
    AnalyticsEvents.patchDownloadComplete,
    AnalyticsEvents.patchDownloadFail,
  };

  Future<void> call(TrackEventParams params) {
    final screen = _systemEvents.contains(params.eventName)
        ? 'system'
        : _screenName?.call();
    return _repository.trackEvent(
      params.eventName,
      attributes: screen == null
          ? params.attributes
          : {AnalyticsParams.screenName: screen, ...?params.attributes},
    );
  }
}
