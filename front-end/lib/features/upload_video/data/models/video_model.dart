import 'package:freezed_annotation/freezed_annotation.dart';

part 'video_model.freezed.dart';
part 'video_model.g.dart';

@freezed
class VideoModel with _$VideoModel {
  const factory VideoModel({
    required String id,
    required String filename,
    required String status,
    required DateTime uploadedAt,
    int? duration,
    int? fileSize,
    String? location,
    DateTime? processedAt,
    int? detectedCount,
    String? errorMessage,
  }) = _VideoModel;

  factory VideoModel.fromJson(Map<String, dynamic> json) =>
      _$VideoModelFromJson(json);
}

// Matches the actual backend response: { message, infractions_créées, ids }
@freezed
class VideoUploadResult with _$VideoUploadResult {
  const factory VideoUploadResult({
    required String message,
    required int infractionsCount,
    required List<String> infractionIds,
  }) = _VideoUploadResult;

  factory VideoUploadResult.fromJson(Map<String, dynamic> json) {
    return VideoUploadResult(
      message: json['message'] as String? ?? '',
      infractionsCount: json['infractions_créées'] as int? ?? 0,
      infractionIds: ((json['ids'] as List?) ?? [])
          .map((e) => e.toString())
          .toList(),
    );
  }
}

@freezed
class DetectionResult with _$DetectionResult {
  const factory DetectionResult({
    required String id,
    required String videoId,
    required String type,
    required double confidence,
    required double timestamp,
    String? vehiclePlate,
    String? frameUrl,
    String? description,
    Map<String, dynamic>? metadata,
  }) = _DetectionResult;

  factory DetectionResult.fromJson(Map<String, dynamic> json) =>
      _$DetectionResultFromJson(json);
}

@freezed
class VideoResultsResponse with _$VideoResultsResponse {
  const factory VideoResultsResponse({
    required VideoModel video,
    required List<DetectionResult> results,
    int? totalDetections,
  }) = _VideoResultsResponse;

  factory VideoResultsResponse.fromJson(Map<String, dynamic> json) =>
      _$VideoResultsResponseFromJson(json);
}
