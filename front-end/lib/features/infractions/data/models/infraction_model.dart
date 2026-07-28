import 'package:freezed_annotation/freezed_annotation.dart';

part 'infraction_model.freezed.dart';
part 'infraction_model.g.dart';

@freezed
class InfractionModel with _$InfractionModel {
  const factory InfractionModel({
    required String id,
    required String vehiclePlate,
    required String type,
    required String severity,
    required String status,
    required DateTime detectedAt,
    String? location,
    double? latitude,
    double? longitude,
    String? imageUrl,
    String? videoId,
    String? description,
    String? agentId,
    String? agentName,
    double? fineAmount,
    DateTime? processedAt,
  }) = _InfractionModel;

  factory InfractionModel.fromJson(Map<String, dynamic> json) =>
      _$InfractionModelFromJson(json);
}
