import 'package:equatable/equatable.dart';

import '../../domain/entities/notification_message.dart';

abstract class NotificationState extends Equatable {
  const NotificationState({this.unreadCount = 0});

  final int unreadCount;

  @override
  List<Object?> get props => <Object?>[unreadCount];
}

class NotificationInitial extends NotificationState {
  const NotificationInitial({super.unreadCount});
}

class NotificationLoading extends NotificationState {
  const NotificationLoading({super.unreadCount});
}

class NotificationLoaded extends NotificationState {
  const NotificationLoaded({
    required this.notifications,
    required this.notificationEnabled,
    this.isProcessing = false,
    this.isLoadingMore = false,
    this.hasMore = true,
    this.currentPage = 1,
    super.unreadCount,
  });

  final List<NotificationMessage> notifications;
  final bool notificationEnabled;
  final bool isProcessing;
  final bool isLoadingMore;
  final bool hasMore;
  final int currentPage;

  @override
  List<Object?> get props => <Object?>[
        notifications,
        notificationEnabled,
        isProcessing,
        isLoadingMore,
        hasMore,
        currentPage,
        unreadCount,
      ];

  NotificationLoaded copyWith({
    List<NotificationMessage>? notifications,
    bool? notificationEnabled,
    bool? isProcessing,
    bool? isLoadingMore,
    bool? hasMore,
    int? currentPage,
    int? unreadCount,
  }) {
    return NotificationLoaded(
      notifications: notifications ?? this.notifications,
      notificationEnabled: notificationEnabled ?? this.notificationEnabled,
      isProcessing: isProcessing ?? this.isProcessing,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      hasMore: hasMore ?? this.hasMore,
      currentPage: currentPage ?? this.currentPage,
      unreadCount: unreadCount ?? this.unreadCount,
    );
  }
}

class NotificationError extends NotificationState {
  const NotificationError(
    this.message, {
    super.unreadCount,
    this.isNetworkError = false,
  });

  final String message;

  /// The load failed for lack of a connection, not because the server refused.
  final bool isNetworkError;

  @override
  List<Object?> get props => <Object?>[message, unreadCount, isNetworkError];
}
