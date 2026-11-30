import '../../data/datasources/analytics_datasource.dart';
import '../../domain/repositories/analytics_repository.dart';

class AnalyticsRepositoryImpl implements AnalyticsRepository {
  AnalyticsRepositoryImpl({required AnalyticsDatasource datasource})
      : _datasource = datasource;

  final AnalyticsDatasource _datasource;

  @override
  Future<void> trackEvent(
    String eventName, {
    Map<String, dynamic>? attributes,
  }) =>
      _datasource.trackEvent(eventName, attributes: attributes);
}
