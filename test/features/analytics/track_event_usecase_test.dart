import 'package:flutter_test/flutter_test.dart';
import 'package:app_starter/features/analytics/domain/constants/analytics_events.dart';
import 'package:app_starter/features/analytics/domain/repositories/analytics_repository.dart';
import 'package:app_starter/features/analytics/domain/usecases/track_event_usecase.dart';

class _Repo implements AnalyticsRepository {
  Map<String, dynamic>? last;

  @override
  Future<void> trackEvent(
    String eventName, {
    Map<String, dynamic>? attributes,
  }) async =>
      last = attributes;
}

void main() {
  test('every event carries the current screen_name', () async {
    final repo = _Repo();
    await TrackEventUseCase(repository: repo, screenName: () => 'account')(
      const TrackEventParams(eventName: 'e', attributes: {'a': 1}),
    );
    expect(repo.last, {AnalyticsParams.screenName: 'account', 'a': 1});
  });

  test('a screen_name the event sets itself wins', () async {
    final repo = _Repo();
    await TrackEventUseCase(repository: repo, screenName: () => 'account')(
      const TrackEventParams(
        eventName: 'e',
        attributes: {AnalyticsParams.screenName: 'home'},
      ),
    );
    expect(repo.last, {AnalyticsParams.screenName: 'home'});
  });

  test('a background event reports screen_name system', () async {
    final repo = _Repo();
    await TrackEventUseCase(repository: repo, screenName: () => 'home')(
      const TrackEventParams(eventName: AnalyticsEvents.patchDownloadFail),
    );
    expect(repo.last, {AnalyticsParams.screenName: 'system'});
  });

  test('no screen yet leaves the attributes as they are', () async {
    final repo = _Repo();
    await TrackEventUseCase(repository: repo, screenName: () => null)(
      const TrackEventParams(eventName: 'e'),
    );
    expect(repo.last, isNull);
  });
}
