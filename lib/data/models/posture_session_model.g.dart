// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'posture_session_model.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class PostureSessionModelAdapter extends TypeAdapter<PostureSessionModel> {
  @override
  final int typeId = 0;

  @override
  PostureSessionModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return PostureSessionModel(
      id: fields[0] as String,
      startTime: fields[1] as DateTime,
      endTime: fields[2] as DateTime,
      durationSeconds: fields[3] as int,
      goodPostureSeconds: fields[4] as int,
      badPostureSeconds: fields[5] as int,
      postureScore: fields[6] as double,
    );
  }

  @override
  void write(BinaryWriter writer, PostureSessionModel obj) {
    writer
      ..writeByte(7)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.startTime)
      ..writeByte(2)
      ..write(obj.endTime)
      ..writeByte(3)
      ..write(obj.durationSeconds)
      ..writeByte(4)
      ..write(obj.goodPostureSeconds)
      ..writeByte(5)
      ..write(obj.badPostureSeconds)
      ..writeByte(6)
      ..write(obj.postureScore);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PostureSessionModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
