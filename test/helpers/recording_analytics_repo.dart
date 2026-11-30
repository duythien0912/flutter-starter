import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:app_starter/core/di/service_locator.dart';
import 'package:app_starter/features/analytics/domain/repositories/analytics_repository.dart';
import 'package:app_starter/features/analytics/domain/usecases/track_event_usecase.dart';

class RecordingAnalyticsRepo implements AnalyticsRepository {
  RecordingAnalyticsRepo({this.error, this.gate});

  final events = <MapEntry<String, Map<String, dynamic>?>>[];

  /// When set, every dispatch throws it — models an analytics backend that
  /// blows up rather than swallowing its own failures.
  Object? error;

  /// When set, every dispatch parks on it — models a dispatch that hangs
  /// instead of failing, which is what a timeout has to protect against.
  Completer<void>? gate;

  /// Attributes of every recorded [event], oldest first.
  List<Map<String, dynamic>?> named(String event) => [
        for (final e in events)
          if (e.key == event) e.value,
      ];

  List<String> get names => [for (final e in events) e.key];

  @override
  Future<void> trackEvent(
    String eventName, {
    Map<String, dynamic>? attributes,
  }) async {
    if (gate != null) await gate!.future;
    if (error != null) throw error!;
    events.add(MapEntry(eventName, attributes));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Registers a fresh [RecordingAnalyticsRepo] behind [TrackEventUseCase] in
/// [getIt] for one test and unregisters it afterwards.
Future<RecordingAnalyticsRepo> registerRecordingAnalytics() async {
  final repo = RecordingAnalyticsRepo();
  if (getIt.isRegistered<TrackEventUseCase>()) {
    await getIt.unregister<TrackEventUseCase>();
  }
  getIt.registerSingleton<TrackEventUseCase>(
    TrackEventUseCase(repository: repo),
  );
  addTearDown(() async {
    if (getIt.isRegistered<TrackEventUseCase>()) {
      await getIt.unregister<TrackEventUseCase>();
    }
  });
  return repo;
}
