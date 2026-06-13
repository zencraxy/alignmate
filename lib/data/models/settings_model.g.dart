// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'settings_model.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class SettingsModelAdapter extends TypeAdapter<SettingsModel> {
  @override
  final int typeId = 1;

  @override
  SettingsModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return SettingsModel(
      neckThreshold: fields[0] as double,
      shoulderThreshold: fields[1] as double,
      alertDelaySeconds: fields[2] as int,
      isVibrationEnabled: fields[3] as bool,
      isNotificationEnabled: fields[4] as bool,
      forwardHeadSensitivity: fields[5] as double,
      baselineNoseToShoulderRatio: fields[6] as double?,
      baselineNeckTilt: fields[7] as double?,
      serverUrl: (fields[8] as String?) ?? 'http://localhost:5000',
    );
  }

  @override
  void write(BinaryWriter writer, SettingsModel obj) {
    writer
      ..writeByte(9)
      ..writeByte(0)
      ..write(obj.neckThreshold)
      ..writeByte(1)
      ..write(obj.shoulderThreshold)
      ..writeByte(2)
      ..write(obj.alertDelaySeconds)
      ..writeByte(3)
      ..write(obj.isVibrationEnabled)
      ..writeByte(4)
      ..write(obj.isNotificationEnabled)
      ..writeByte(5)
      ..write(obj.forwardHeadSensitivity)
      ..writeByte(6)
      ..write(obj.baselineNoseToShoulderRatio)
      ..writeByte(7)
      ..write(obj.baselineNeckTilt)
      ..writeByte(8)
      ..write(obj.serverUrl);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SettingsModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
