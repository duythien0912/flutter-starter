import 'dart:async';

abstract class AppEvent {
  const AppEvent();
}

class AppForegroundRefreshRequestedEvent extends AppEvent {
  const AppForegroundRefreshRequestedEvent();
}

class NotificationReceivedEvent extends AppEvent {
  const NotificationReceivedEvent();
}

class NotificationTappedEvent extends AppEvent {
  const NotificationTappedEvent([this.data]);

  final Object? data;
}

class ConnectivityRestoredEvent extends AppEvent {
  const ConnectivityRestoredEvent();
}

class RemoteConfigUpdatedEvent extends AppEvent {
  const RemoteConfigUpdatedEvent();
}

class AppEventBus {
  final _controller = StreamController<AppEvent>.broadcast();

  void fire(AppEvent event) => _controller.add(event);

  Stream<T> on<T extends AppEvent>() =>
      _controller.stream.where((e) => e is T).cast<T>();

  void dispose() => _controller.close();
}
