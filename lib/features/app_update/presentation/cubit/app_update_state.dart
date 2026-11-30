import 'package:equatable/equatable.dart';

sealed class AppUpdateState extends Equatable {
  const AppUpdateState();

  @override
  List<Object?> get props => [];
}

final class AppUpdateInitial extends AppUpdateState {
  const AppUpdateInitial();
}

final class AppUpdateChecking extends AppUpdateState {
  const AppUpdateChecking();
}

final class AppUpdateRequired extends AppUpdateState {
  final String storeUrl;
  const AppUpdateRequired(this.storeUrl);

  @override
  List<Object?> get props => [storeUrl];
}

final class AppUpdateNotRequired extends AppUpdateState {
  const AppUpdateNotRequired();
}
