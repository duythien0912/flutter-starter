import '../../domain/entities/update_config.dart';

class UpdateConfigModel extends UpdateConfig {
  const UpdateConfigModel({
    required super.minimumVersionAndroid,
    required super.minimumVersionIos,
    required super.storeUrlAndroid,
    required super.storeUrlIos,
  });

  factory UpdateConfigModel.fromMap(Map<String, dynamic> map) {
    return UpdateConfigModel(
      minimumVersionAndroid:
          map['force_update_minimum_version_android'] as String? ?? '1.0.0',
      minimumVersionIos:
          map['force_update_minimum_version_ios'] as String? ?? '1.0.0',
      storeUrlAndroid: map['force_update_store_url_android'] as String? ?? '',
      storeUrlIos: map['force_update_store_url_ios'] as String? ?? '',
    );
  }
}
