import 'dart:typed_data';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/video_model.dart';
import '../../data/services/video_api_service.dart';

final videoListProvider = FutureProvider<List<VideoModel>>((ref) async {
  return ref.read(videoApiServiceProvider).getVideoList();
});

final videoResultsProvider =
    FutureProvider.family<VideoResultsResponse, String>((ref, videoId) async {
  return ref.read(videoApiServiceProvider).getResults(videoId);
});

enum UploadStatus { idle, uploading, success, error }

class UploadState {
  final UploadStatus status;
  final double progress;
  final String? errorMessage;
  final VideoUploadResult? result;

  const UploadState({
    this.status = UploadStatus.idle,
    this.progress = 0,
    this.errorMessage,
    this.result,
  });

  UploadState copyWith({
    UploadStatus? status,
    double? progress,
    String? errorMessage,
    VideoUploadResult? result,
  }) {
    return UploadState(
      status: status ?? this.status,
      progress: progress ?? this.progress,
      errorMessage: errorMessage ?? this.errorMessage,
      result: result ?? this.result,
    );
  }
}

class UploadNotifier extends StateNotifier<UploadState> {
  final VideoApiService _service;
  UploadNotifier(this._service) : super(const UploadState());

  Future<void> upload(
    Uint8List bytes,
    String filename, {
    String? location,
    bool redlight = false,
  }) async {
    state = state.copyWith(
        status: UploadStatus.uploading, progress: 0, errorMessage: null);
    try {
      final result = await _service.uploadVideoBytes(
        bytes,
        filename,
        location: location,
        redlight: redlight,
        onProgress: (sent, total) {
          if (total > 0) {
            // Sending finishes at 1.0, but the backend still needs to run
            // AI processing afterwards — cap at 0.95 until the response arrives.
            state = state.copyWith(progress: (sent / total) * 0.95);
          }
        },
      );
      state = state.copyWith(
          status: UploadStatus.success, progress: 1, result: result);
    } catch (e) {
      state = state.copyWith(
          status: UploadStatus.error, errorMessage: e.toString());
    }
  }

  void reset() => state = const UploadState();
}

final uploadProvider =
    StateNotifierProvider<UploadNotifier, UploadState>((ref) {
  return UploadNotifier(ref.read(videoApiServiceProvider));
});
