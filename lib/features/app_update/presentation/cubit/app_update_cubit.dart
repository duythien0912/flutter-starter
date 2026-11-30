import 'dart:async';

import 'package:app_starter/shared/cubits/safe_cubit.dart';

import '../../../../core/events/app_event_bus.dart';
import '../../../analytics/domain/constants/analytics_events.dart';
import '../../../analytics/domain/usecases/track_event_usecase.dart';
import '../../domain/usecases/check_force_update_usecase.dart' as uc
    show CheckForceUpdateUseCase, AppUpdateRequired, AppUpdateNotRequired;
import 'app_update_state.dart';

class AppUpdateCubit extends SafeCubit<AppUpdateState> {
  final uc.CheckForceUpdateUseCase _checkForceUpdateUseCase;
  final TrackEventUseCase? _trackEvent;
  late final StreamSubscription<RemoteConfigUpdatedEvent> _configUpdatedSub;

  AppUpdateCubit(
    this._checkForceUpdateUseCase,
    AppEventBus eventBus, {
    TrackEventUseCase? trackEvent,
  })  : _trackEvent = trackEvent,
        super(const AppUpdateInitial()) {
    _configUpdatedSub = eventBus.on<RemoteConfigUpdatedEvent>().listen(
          (_) => checkForUpdate(),
        );
  }

  Future<void> checkForUpdate() async {
    // The overlay is already up: no re-check.
    if (state is AppUpdateRequired) return;

    emit(const AppUpdateChecking());

    final result = await _checkForceUpdateUseCase();

    result.fold(
      (_) => emit(const AppUpdateNotRequired()),
      (checkResult) {
        switch (checkResult) {
          case uc.AppUpdateRequired(:final storeUrl):
            emit(AppUpdateRequired(storeUrl));
            unawaited(_trackEvent?.call(const TrackEventParams(
              eventName: AnalyticsEvents.dialogView,
              attributes: {
                AnalyticsParams.dialogName: AnalyticsDialogNames.appUpdate,
              },
            )));
          case uc.AppUpdateNotRequired():
            emit(const AppUpdateNotRequired());
        }
      },
    );
  }

  @override
  Future<void> close() {
    _configUpdatedSub.cancel();
    return super.close();
  }
}
