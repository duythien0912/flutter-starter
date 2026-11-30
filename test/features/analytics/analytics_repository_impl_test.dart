import 'package:flutter_test/flutter_test.dart';
import 'package:app_starter/features/analytics/data/datasources/analytics_datasource.dart';
import 'package:app_starter/features/analytics/data/repositories/analytics_repository_impl.dart';

class _Capture implements AnalyticsDatasource {
  String? name;
  Map<String, dynamic>? attributes;

  @override
  Future<void> trackEvent(String eventName,
      {Map<String, dynamic>? attributes}) async {
    name = eventName;
    this.attributes = attributes;
  }
}

void main() {
  test('passes the event through unchanged', () async {
    final ds = _Capture();
    await AnalyticsRepositoryImpl(datasource: ds).trackEvent('button_click',
        attributes: {'screen_name': 'point-ledger', 'element_name': 'x'});
    expect(ds.name, 'button_click');
    expect(ds.attributes, {'screen_name': 'point-ledger', 'element_name': 'x'});
  });
}
