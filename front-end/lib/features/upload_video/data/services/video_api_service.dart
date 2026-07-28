import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/network/network_exception.dart';
import '../models/video_model.dart';

final videoApiServiceProvider = Provider<VideoApiService>((ref) {
  return VideoApiService(ref.read(dioClientProvider));
});

class VideoApiService {
  final DioClient _client;
  VideoApiService(this._client);

  Future<VideoUploadResult> uploadVideoBytes(
    Uint8List bytes,
    String filename, {
    String? location,
    bool redlight = false,
    void Function(int sent, int total)? onProgress,
  }) async {
    try {
      final formData = FormData.fromMap({
        'file': MultipartFile.fromBytes(bytes, filename: filename),
        if (location != null && location.isNotEmpty) 'location': location,
      });

      final response = await _client.post(
        redlight ? ApiConstants.videoUploadRedlight : ApiConstants.videoUpload,
        data: formData,
        // Large videos can take several minutes to upload + AI-process on the backend
        options: Options(
          sendTimeout: const Duration(minutes: 10),
          receiveTimeout: const Duration(minutes: 10),
        ),
        onSendProgress: onProgress,
      );

      return VideoUploadResult.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw NetworkException.fromDioError(e);
    }
  }

  Future<VideoResultsResponse> getResults(String videoId) async {
    try {
      final response = await _client.get(ApiConstants.videoResults(videoId));
      return VideoResultsResponse.fromJson(
          response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw NetworkException.fromDioError(e);
    }
  }

  Future<List<VideoModel>> getVideoList() async {
    try {
      final response = await _client.get(ApiConstants.videoList);
      final list = response.data as List<dynamic>;
      return list
          .map((e) => VideoModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw NetworkException.fromDioError(e);
    }
  }
}
