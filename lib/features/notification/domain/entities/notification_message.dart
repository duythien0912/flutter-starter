import 'dart:convert';

import 'package:equatable/equatable.dart';

/// Delivery status of a notification message (matches BE MessageStatus).
enum MessageStatus {
  pending,
  processing,
  sent,
  failed,
  retrying,
  dlq,
  read;

  static MessageStatus fromString(String? value) {
    switch (value?.toUpperCase()) {
      case 'PENDING':
        return MessageStatus.pending;
      case 'PROCESSING':
        return MessageStatus.processing;
      case 'SENT':
        return MessageStatus.sent;
      case 'FAILED':
        return MessageStatus.failed;
      case 'RETRYING':
        return MessageStatus.retrying;
      case 'DLQ':
        return MessageStatus.dlq;
      case 'READ':
        return MessageStatus.read;
      default:
        return MessageStatus.pending;
    }
  }
}

/// Notification message entity matching the BE message-log item.
class NotificationMessage extends Equatable {
  const NotificationMessage({
    required this.id,
    required this.channel,
    this.recipient,
    this.subject,
    this.body,
    this.status = MessageStatus.pending,
    this.providerId,
    this.metadata = const <String, dynamic>{},
    this.sentAt,
    this.createdAt,
  });

  final int id;
  final String channel;
  final String? recipient;
  final String? subject;
  final String? body;
  final MessageStatus status;
  final String? providerId;
  final Map<String, dynamic> metadata;
  final DateTime? sentAt;
  final DateTime? createdAt;

  String get title => subject ?? '';

  String get message => body ?? '';

  bool get isRead => status == MessageStatus.read;

  String? get imageUrl =>
      _nonEmpty(
        metadata['image'],
      ) ??
      _nonEmpty(
        metadata['image_url'],
      ) ??
      _nonEmpty(
        metadata['cover_image_url'],
      );

  String? get deepLink =>
      _nonEmpty(
        metadata['deeplink'],
      ) ??
      _nonEmpty(
        metadata['deep_link'],
      );

  String? get externalLink =>
      _nonEmpty(
        metadata['externallink'],
      ) ??
      _nonEmpty(
        metadata['external_link'],
      );

  NotificationMessage copyWith({
    int? id,
    String? channel,
    String? recipient,
    String? subject,
    String? body,
    MessageStatus? status,
    String? providerId,
    Map<String, dynamic>? metadata,
    DateTime? sentAt,
    DateTime? createdAt,
  }) {
    return NotificationMessage(
      id: id ?? this.id,
      channel: channel ?? this.channel,
      recipient: recipient ?? this.recipient,
      subject: subject ?? this.subject,
      body: body ?? this.body,
      status: status ?? this.status,
      providerId: providerId ?? this.providerId,
      metadata: metadata ?? this.metadata,
      sentAt: sentAt ?? this.sentAt,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  /// Parse from BE API response JSON.
  factory NotificationMessage.fromJson(Map<String, dynamic> json) {
    return NotificationMessage(
      id: (json['id'] as num?)?.toInt() ?? 0,
      channel: (json['channel'] as String?) ?? 'push',
      recipient: json['recipient'] as String?,
      subject: json['subject'] as String?,
      body: json['body'] as String?,
      status: MessageStatus.fromString(json['status'] as String?),
      providerId: json['provider_id']?.toString(),
      metadata: json['metadata'] is Map<String, dynamic>
          ? json['metadata'] as Map<String, dynamic>
          : const <String, dynamic>{},
      sentAt: _parseDateTime(json['sent_at']),
      createdAt: _parseDateTime(json['created_at']),
    );
  }

  static DateTime? _parseDateTime(dynamic value) {
    if (value is String && value.isNotEmpty) {
      return DateTime.tryParse(value);
    }
    return null;
  }

  static String? _nonEmpty(dynamic value) {
    final String? str = value?.toString();
    return (str != null && str.isNotEmpty) ? str : null;
  }

  /// Parses the FCM `navigation` field (JSON string or map) into a map with
  /// `deeplink`, `externallink` and `image` keys.
  static Map<String, dynamic> parseNavigation(dynamic nav) {
    if (nav is Map<String, dynamic>) return nav;
    if (nav is String && nav.isNotEmpty) {
      try {
        final decoded = jsonDecode(nav);
        if (decoded is Map<String, dynamic>) return decoded;
      } catch (_) {
        return const <String, dynamic>{};
      }
    }
    return const <String, dynamic>{};
  }

  @override
  List<Object?> get props => <Object?>[
        id,
        channel,
        recipient,
        subject,
        body,
        status,
        providerId,
        metadata,
        sentAt,
        createdAt,
      ];
}
