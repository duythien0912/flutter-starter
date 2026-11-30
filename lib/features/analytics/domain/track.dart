import 'dart:async';

import '../../../core/di/service_locator.dart';
import '../../../core/error/failures.dart';
import 'constants/analytics_events.dart';
import 'usecases/track_event_usecase.dart';

// Fire-and-forget: never throws, and a no-op when analytics isn't registered (widget tests).
void trackEvent(String eventName, [Map<String, Object?> params = const {}]) {
  try {
    if (!getIt.isRegistered<TrackEventUseCase>()) return;
    unawaited(getIt<TrackEventUseCase>()(
      TrackEventParams(eventName: eventName, attributes: params),
    ).catchError((Object _) {}));
  } catch (_) {}
}

Map<String, Object?> failureParams(Failure failure) => {
      AnalyticsParams.failReason: failure is NetworkFailure
          ? AnalyticsFailReasons.networkError
          : AnalyticsFailReasons.serverError,
      AnalyticsParams.failType: AnalyticsFailTypes.systemError,
    };

void trackScreenState(
  String screenState, {
  String? featureId,
  Failure? failure,
}) =>
    trackEvent(AnalyticsEvents.screenStateView, {
      AnalyticsParams.screenState: screenState,
      if (featureId != null) AnalyticsParams.featureId: featureId,
      if (failure != null)
        AnalyticsParams.failReason:
            failureParams(failure)[AnalyticsParams.failReason],
    });

void trackScreenStateForFailure(Failure failure, {String? featureId}) =>
    trackScreenState(
      failure is NetworkFailure
          ? AnalyticsScreenStates.noNetwork
          : AnalyticsScreenStates.serverError,
      featureId: featureId,
      failure: failure,
    );

void trackScreenRetry(
  String retryMethod, {
  required String screenState,
  String? featureId,
}) =>
    trackEvent(AnalyticsEvents.screenRetry, {
      AnalyticsParams.retryMethod: retryMethod,
      AnalyticsParams.screenState: screenState,
      if (featureId != null) AnalyticsParams.featureId: featureId,
    });
