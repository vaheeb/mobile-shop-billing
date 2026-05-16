import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:uuid/uuid.dart';
import 'package:money_management/data/models/notification_model.dart';
import 'package:money_management/data/services/notification_service.dart';

/// Central notification manager — all modules use this ONE entry point.
/// Creates in-app + OS notifications, enforces max 10 limit.
class InAppNotificationManager {
  static const int _maxNotifications = 10;

  /// Create a notification: saves to Hive + fires OS notification.
  /// Call from anywhere (background tasks, UI, services).
  static Future<void> create({
    required String title,
    required String body,
    NotificationType type = NotificationType.info,
    String? actionType,
    String? actionPayload,
    int? osNotificationId,
  }) async {
    try {
      // Get the active notification box
      final box = _getBox();
      if (box == null) return;

      final notification = InAppNotificationModel(
        id: const Uuid().v4(),
        title: title,
        body: body,
        type: type,
        createdAt: DateTime.now(),
        actionType: actionType,
        actionPayload: actionPayload,
      );

      // Save to Hive
      await box.put(notification.id, notification);

      // Enforce max 10 limit
      await _enforceLimit(box);

      // Fire OS notification
      await NotificationService.showNotification(
        id: osNotificationId ?? notification.id.hashCode.abs() % 10000,
        title: title,
        body: body,
      );
    } catch (e) {
      debugPrint('InAppNotificationManager.create error: $e');
      // Fallback: at least try OS notification
      try {
        await NotificationService.showNotification(
          id: osNotificationId ?? title.hashCode.abs() % 10000,
          title: title,
          body: body,
        );
      } catch (_) {}
    }
  }

  /// Get all notifications sorted by newest first.
  static List<InAppNotificationModel> getAll() {
    final box = _getBox();
    if (box == null) return [];
    final list = box.values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  /// Get unread count.
  static int getUnreadCount() {
    final box = _getBox();
    if (box == null) return 0;
    return box.values.where((n) => !n.isRead).length;
  }

  /// Mark a single notification as read.
  static Future<void> markRead(String id) async {
    final box = _getBox();
    if (box == null) return;
    final n = box.get(id);
    if (n != null && !n.isRead) {
      n.isRead = true;
      await n.save();
    }
  }

  /// Mark all notifications as read.
  static Future<void> markAllRead() async {
    final box = _getBox();
    if (box == null) return;
    for (final n in box.values) {
      if (!n.isRead) {
        n.isRead = true;
        await n.save();
      }
    }
  }

  /// Delete a notification.
  static Future<void> delete(String id) async {
    final box = _getBox();
    if (box == null) return;
    await box.delete(id);
  }

  /// Enforce max 10 notifications — delete oldest.
  static Future<void> _enforceLimit(Box<InAppNotificationModel> box) async {
    if (box.length <= _maxNotifications) return;
    final sorted = box.values.toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    final toDelete = sorted.take(box.length - _maxNotifications);
    for (final n in toDelete) {
      await box.delete(n.id);
    }
  }

  /// Get the active notification box, or null if not open.
  static Box<InAppNotificationModel>? _getBox() {
    try {
      final settings = Hive.box('settings');
      final email = settings.get('currentUserEmail') as String?;
      if (email == null) return null;
      final prefix = email.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '_');
      final activeId = settings.get('activeWorkspaceId_$prefix', defaultValue: 'personal') as String;
      final boxName = 'ntf_${prefix}_$activeId';
      if (!Hive.isBoxOpen(boxName)) return null;
      return Hive.box<InAppNotificationModel>(boxName);
    } catch (_) {
      return null;
    }
  }
}
