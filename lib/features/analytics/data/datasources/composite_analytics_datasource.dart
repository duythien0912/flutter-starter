import 'dart:developer';

import 'analytics_datasource.dart';

class CompositeAnalyticsDatasource implements AnalyticsDatasource {
  CompositeAnalyticsDatasource({required List<AnalyticsDatasource> datasources})
      : _datasources = datasources;

  final List<AnalyticsDatasource> _datasources;

  @override
  Future<void> trackEvent(
    String eventName, {
    Map<String, dynamic>? attributes,
  }) async {
    await Future.wait(
      _datasources.map(
        (ds) => ds
            .trackEvent(eventName, attributes: attributes)
            .catchError((Object e) {
          log(
            'Analytics dispatch failed for ${ds.runtimeType}: $e',
            name: 'CompositeAnalyticsDatasource',
          );
        }),
      ),
    );
  }
}
