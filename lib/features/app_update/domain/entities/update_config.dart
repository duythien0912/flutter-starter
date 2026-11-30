import 'package:equatable/equatable.dart';

class UpdateConfig extends Equatable {
  final String minimumVersionAndroid;
  final String minimumVersionIos;
  final String storeUrlAndroid;
  final String storeUrlIos;

  const UpdateConfig({
    required this.minimumVersionAndroid,
    required this.minimumVersionIos,
    required this.storeUrlAndroid,
    required this.storeUrlIos,
  });

  @override
  List<Object?> get props => [
        minimumVersionAndroid,
        minimumVersionIos,
        storeUrlAndroid,
        storeUrlIos,
      ];
}
