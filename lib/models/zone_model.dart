import 'package:json_annotation/json_annotation.dart';

part 'zone_model.g.dart';

enum DurationUnit { hours, days }

@JsonSerializable()
class ZoneModel {
  final String id;
  final String userId;
  final String title;
  final String description;
  final double lat;
  final double lng;
  final double radius; // in meters
  final int durationValue; // numeric value
  final DurationUnit durationUnit; // hours or days
  final DateTime createdAt;

  ZoneModel({
    required this.id,
    required this.userId,
    required this.title,
    required this.description,
    required this.lat,
    required this.lng,
    required this.radius,
    required this.durationValue,
    required this.durationUnit,
    required this.createdAt,
  });

  factory ZoneModel.fromJson(Map<String, dynamic> json) => _$ZoneModelFromJson(json);
  Map<String, dynamic> toJson() => _$ZoneModelToJson(this);
}
