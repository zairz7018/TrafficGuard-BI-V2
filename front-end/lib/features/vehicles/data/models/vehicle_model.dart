import 'package:freezed_annotation/freezed_annotation.dart';

part 'vehicle_model.freezed.dart';
part 'vehicle_model.g.dart';

@freezed
class VehicleModel with _$VehicleModel {
  const factory VehicleModel({
    required String id,
    required String plate,
    required String brand,
    required String model,
    required String color,
    required int year,
    required String status,
    String? ownerName,
    String? ownerPhone,
    String? ownerNationalId,
    String? type,
    String? registrationNumber,
    DateTime? registrationExpiry,
    DateTime? insuranceExpiry,
    required int infractionCount,
    DateTime? lastSeenAt,
    String? lastLocation,
  }) = _VehicleModel;

  factory VehicleModel.fromJson(Map<String, dynamic> json) =>
      _$VehicleModelFromJson(json);
}

@freezed
class VehicleHistory with _$VehicleHistory {
  const factory VehicleHistory({
    required String id,
    required String vehicleId,
    required String eventType,
    required String description,
    required DateTime occurredAt,
    String? location,
    String? agentId,
  }) = _VehicleHistory;

  factory VehicleHistory.fromJson(Map<String, dynamic> json) =>
      _$VehicleHistoryFromJson(json);
}
