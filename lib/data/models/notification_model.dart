import 'package:hive/hive.dart';

part 'notification_model.g.dart';

@HiveType(typeId: 13)
enum NotificationType {
  @HiveField(0)
  info,
  @HiveField(1)
  warning,
  @HiveField(2)
  success,
  @HiveField(3)
  actionRequired,
}

@HiveType(typeId: 12)
class InAppNotificationModel extends HiveObject {
  @HiveField(0)
  final String id;
  @HiveField(1)
  final String title;
  @HiveField(2)
  final String body;
  @HiveField(3)
  final NotificationType type;
  @HiveField(4)
  final DateTime createdAt;
  @HiveField(5)
  bool isRead;
  @HiveField(6)
  final String? actionType; // "add_transaction", "open_recurring", "backup", null
  @HiveField(7)
  final String? actionPayload; // JSON string

  InAppNotificationModel({
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    required this.createdAt,
    this.isRead = false,
    this.actionType,
    this.actionPayload,
  });

  factory InAppNotificationModel.fromJson(Map<String, dynamic> json) => InAppNotificationModel(
    id: json['id'] as String,
    title: json['title'] as String,
    body: json['body'] as String,
    type: NotificationType.values.byName(json['type'] as String),
    createdAt: DateTime.parse(json['created_at'] as String),
    isRead: (json['is_read'] as int) == 1,
    actionType: json['action_type'] as String?,
    actionPayload: json['action_payload'] as String?,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'body': body,
    'type': type.name,
    'created_at': createdAt.toIso8601String(),
    'is_read': isRead ? 1 : 0,
    'action_type': actionType,
    'action_payload': actionPayload,
  };
}
