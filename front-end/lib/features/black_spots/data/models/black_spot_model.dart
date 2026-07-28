import 'package:freezed_annotation/freezed_annotation.dart';

part 'black_spot_model.freezed.dart';
part 'black_spot_model.g.dart';

@freezed
class BlackSpotModel with _$BlackSpotModel {
  const factory BlackSpotModel({
    required String id,
    required String name,
    required String riskLevel,
    required double latitude,
    required double longitude,
    String? description,
    String? address,
    int? accidentCount,
    int? infractionCount,
    String? roadType,
    String? causeDescription,
    String? recommendedAction,
    @Default(true) bool isActive,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? createdBy,
  }) = _BlackSpotModel;

  factory BlackSpotModel.fromJson(Map<String, dynamic> json) =>
      _$BlackSpotModelFromJson(json);
}
