// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'recurring_model.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class RecurringTransactionModelAdapter
    extends TypeAdapter<RecurringTransactionModel> {
  @override
  final int typeId = 9;

  @override
  RecurringTransactionModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return RecurringTransactionModel(
      id: fields[0] as String,
      name: fields[1] as String,
      amount: fields[2] as double,
      type: fields[3] as TransactionType,
      categoryId: fields[4] as String,
      accountId: fields[5] as String,
      frequency: fields[6] as RecurrenceFrequency,
      customDays: fields[7] as int?,
      nextDueDate: fields[8] as DateTime,
      endDate: fields[9] as DateTime?,
      isActive: fields[10] as bool,
      mode: fields[11] as RecurrenceMode,
      note: fields[12] as String?,
      createdAt: fields[13] as DateTime,
      dueTimeMinutes: fields[14] as int?,
    );
  }

  @override
  void write(BinaryWriter writer, RecurringTransactionModel obj) {
    writer
      ..writeByte(15)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.name)
      ..writeByte(2)
      ..write(obj.amount)
      ..writeByte(3)
      ..write(obj.type)
      ..writeByte(4)
      ..write(obj.categoryId)
      ..writeByte(5)
      ..write(obj.accountId)
      ..writeByte(6)
      ..write(obj.frequency)
      ..writeByte(7)
      ..write(obj.customDays)
      ..writeByte(8)
      ..write(obj.nextDueDate)
      ..writeByte(9)
      ..write(obj.endDate)
      ..writeByte(10)
      ..write(obj.isActive)
      ..writeByte(11)
      ..write(obj.mode)
      ..writeByte(12)
      ..write(obj.note)
      ..writeByte(13)
      ..write(obj.createdAt)
      ..writeByte(14)
      ..write(obj.dueTimeMinutes);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RecurringTransactionModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class RecurrenceFrequencyAdapter extends TypeAdapter<RecurrenceFrequency> {
  @override
  final int typeId = 10;

  @override
  RecurrenceFrequency read(BinaryReader reader) {
    switch (reader.readByte()) {
      case 0:
        return RecurrenceFrequency.daily;
      case 1:
        return RecurrenceFrequency.weekly;
      case 2:
        return RecurrenceFrequency.biweekly;
      case 3:
        return RecurrenceFrequency.monthly;
      case 4:
        return RecurrenceFrequency.custom;
      default:
        return RecurrenceFrequency.daily;
    }
  }

  @override
  void write(BinaryWriter writer, RecurrenceFrequency obj) {
    switch (obj) {
      case RecurrenceFrequency.daily:
        writer.writeByte(0);
        break;
      case RecurrenceFrequency.weekly:
        writer.writeByte(1);
        break;
      case RecurrenceFrequency.biweekly:
        writer.writeByte(2);
        break;
      case RecurrenceFrequency.monthly:
        writer.writeByte(3);
        break;
      case RecurrenceFrequency.custom:
        writer.writeByte(4);
        break;
    }
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RecurrenceFrequencyAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class RecurrenceModeAdapter extends TypeAdapter<RecurrenceMode> {
  @override
  final int typeId = 11;

  @override
  RecurrenceMode read(BinaryReader reader) {
    switch (reader.readByte()) {
      case 0:
        return RecurrenceMode.auto;
      case 1:
        return RecurrenceMode.smart;
      default:
        return RecurrenceMode.auto;
    }
  }

  @override
  void write(BinaryWriter writer, RecurrenceMode obj) {
    switch (obj) {
      case RecurrenceMode.auto:
        writer.writeByte(0);
        break;
      case RecurrenceMode.smart:
        writer.writeByte(1);
        break;
    }
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RecurrenceModeAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
