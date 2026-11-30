abstract class AnalyticsDatasource {
  Future<void> trackEvent(
    String eventName, {
    Map<String, dynamic>? attributes,
  });
}
