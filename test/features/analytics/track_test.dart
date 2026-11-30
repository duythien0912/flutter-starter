import 'package:flutter_test/flutter_test.dart';
import 'package:app_starter/core/di/service_locator.dart';
import 'package:app_starter/core/error/failures.dart';
import 'package:app_starter/features/analytics/domain/track.dart';
import 'package:app_starter/features/analytics/domain/usecases/track_event_usecase.dart';

import 'helpers/recording_analytics_repo.dart';

void main() {
  test('trackEvent is a no-op when analytics is not registered', () async {
    if (getIt.isRegistered<TrackEventUseCase>()) {
      await getIt.unregister<TrackEventUseCase>();
    }
    expect(() => trackEvent('login'), returnsNormally);
  });

  test('trackEvent swallows a failing analytics backend', () async {
    final repo = await registerRecordingAnalytics();
    repo.error = StateError('GA4 down');
    trackEvent('login');
    // An unhandled async error would fail this test.
    await pumpEventQueue();
    expect(repo.events, isEmpty);
  });

  test('trackEvent dispatches name and params', () async {
    final repo = await registerRecordingAnalytics();
    trackEvent('login', {'method': 'phone-otp'});
    await pumpEventQueue();
    expect(repo.named('login'), [
      {'method': 'phone-otp'}
    ]);
  });

  test('failureParams tells network from server errors', () {
    expect(failureParams(const NetworkFailure()),
        {'fail_reason': 'network-error', 'fail_type': 'system-error'});
    expect(failureParams(const ServerFailure()),
        {'fail_reason': 'server-error', 'fail_type': 'system-error'});
  });

  test('trackScreenStateForFailure maps NetworkFailure to no-network',
      () async {
    final repo = await registerRecordingAnalytics();
    trackScreenStateForFailure(const NetworkFailure(), featureId: 'point');
    await pumpEventQueue();
    expect(repo.named('screen_state_view').single, {
      'screen_state': 'no-network',
      'feature_id': 'point',
      'fail_reason': 'network-error',
    });
  });

  test('trackScreenRetry sends method and state', () async {
    final repo = await registerRecordingAnalytics();
    trackScreenRetry('retry-button',
        screenState: 'server-error', featureId: 'redeem');
    await pumpEventQueue();
    expect(repo.named('screen_retry').single, {
      'retry_method': 'retry-button',
      'screen_state': 'server-error',
      'feature_id': 'redeem',
    });
  });

  test('trackEvent swallows a synchronous throw from the use case', () async {
    if (getIt.isRegistered<TrackEventUseCase>()) {
      await getIt.unregister<TrackEventUseCase>();
    }
    getIt.registerSingleton<TrackEventUseCase>(_ThrowingUseCase());
    addTearDown(() => getIt.unregister<TrackEventUseCase>());
    expect(() => trackEvent('login'), returnsNormally);
  });

  test('trackScreenState omits feature_id and fail_reason when null', () async {
    final repo = await registerRecordingAnalytics();
    trackScreenState('empty');
    await pumpEventQueue();
    expect(repo.named('screen_state_view').single, {'screen_state': 'empty'});
  });

  test('trackScreenRetry omits feature_id when null', () async {
    final repo = await registerRecordingAnalytics();
    trackScreenRetry('pull-to-refresh', screenState: 'no-network');
    await pumpEventQueue();
    expect(repo.named('screen_retry').single, {
      'retry_method': 'pull-to-refresh',
      'screen_state': 'no-network',
    });
  });
}

class _ThrowingUseCase implements TrackEventUseCase {
  @override
  Future<void> call(TrackEventParams params) => throw StateError('sync boom');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
