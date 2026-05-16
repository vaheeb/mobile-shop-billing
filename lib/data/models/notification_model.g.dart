// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'notification_model.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class InAppNotificationModelAdapter
    extends TypeAdapter<InAppNotificationModel> {
  @override
  final int typeId = 12;

  @override
  InAppNotificationModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return InAppNotificationModel(
      id: fields[0] as String,
      title: fields[1] as String,
      body: fields[2] as String,
      type: fields[3] as NotificationType,
      createdAt: fields[4] as DateTime,
      isRead: fields[5] as bool,
      actionType: fields[6] as String?,
      actionPayload: fields[7] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, InAppNotificationModel obj) {
    writer
      ..writeByte(8)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.title)
      ..writeByte(2)
      ..write(obj.body)
      ..writeByte(3)
      ..write(obj.type)
      ..writeByte(4)
      ..write(obj.createdAt)
      ..writeByte(5)
      ..write(obj.isRead)
      ..writeByte(6)
      ..write(obj.actionType)
      ..writeByte(7)
      ..write(obj.actionPayload);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is InAppNotificationModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class NotificationTypeAdapter extends TypeAdapter<NotificationType> {
  @override
  final int typeId = 13;

  @override
  NotificationType read(BinaryReader reader) {
    switch (reader.readByte()) {
      case 0:
        return NotificationType.info;
      case 1:
        return NotificationType.warning;
      case 2:
        return NotificationType.success;
      case 3:
        return NotificationType.actionRequired;
      default:
        return NotificationType.info;
    }
  }

  @override
  void write(BinaryWriter writer, NotificationType obj) {
    switch (obj) {
      case NotificationType.info:
        writer.writeByte(0);
        break;
      case NotificationType.warning:
        writer.writeByte(1);
        break;
      case NotificationType.success:
        writer.writeByte(2);
        break;
      case NotificationType.actionRequired:
        writer.writeByte(3);
        break;
    }
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NotificationTypeAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
