// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'zone_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ZoneModel _$ZoneModelFromJson(Map<String, dynamic> json) => ZoneModel(
  id: json['id'] as String,
  userId: json['userId'] as String,
  title: json['title'] as String,
  description: json['description'] as String,
  lat: (json['lat'] as num).toDouble(),
  lng: (json['lng'] as num).toDouble(),
  radius: (json['radius'] as num).toDouble(),
  durationValue: (json['durationValue'] as num).toInt(),
  durationUnit: $enumDecode(_$DurationUnitEnumMap, json['durationUnit']),
  createdAt: DateTime.parse(json['createdAt'] as String),
);

Map<String, dynamic> _$ZoneModelToJson(ZoneModel instance) => <String, dynamic>{
  'id': instance.id,
  'userId': instance.userId,
  'title': instance.title,
  'description': instance.description,
  'lat': instance.lat,
  'lng': instance.lng,
  'radius': instance.radius,
  'durationValue': instance.durationValue,
  'durationUnit': _$DurationUnitEnumMap[instance.durationUnit]!,
  'createdAt': instance.createdAt.toIso8601String(),
};

const _$DurationUnitEnumMap = {
  DurationUnit.hours: 'hours',
  DurationUnit.days: 'days',
};
