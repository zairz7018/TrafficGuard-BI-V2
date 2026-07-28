import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/api_constants.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/network/network_exception.dart';
import '../../../../core/utils/json_utils.dart';
import '../../../../shared/models/pagination_model.dart';
import '../models/black_spot_model.dart';

final blackSpotsApiServiceProvider = Provider<BlackSpotsApiService>((ref) {
  return BlackSpotsApiService(ref.read(dioClientProvider));
});

class BlackSpotsApiService {
  final DioClient _client;
  BlackSpotsApiService(this._client);

  Future<PaginatedResponse<BlackSpotModel>> getBlackSpots({
    int page = AppConstants.defaultPage,
    int pageSize = AppConstants.defaultPageSize,
    String? riskLevel,
    String? search,
  }) async {
    try {
      final response = await _client.get(
        ApiConstants.blackSpots,
        queryParameters: {
          'page': page,
          'page_size': pageSize,
          if (riskLevel != null) 'risk_level': riskLevel,
          if (search != null && search.isNotEmpty) 'search': search,
        },
      );
      final data = response.data;
      if (data is List) {
        final items = data
            .map((e) => BlackSpotModel.fromJson(normalizeJson(e)))
            .toList();
        return PaginatedResponse<BlackSpotModel>(
          items: items,
          total: items.length,
          page: page,
          pageSize: pageSize,
          totalPages: 1,
        );
      }
      return PaginatedResponse.fromJson(
        data as Map<String, dynamic>,
        (e) => BlackSpotModel.fromJson(normalizeJson(e)),
      );
    } on DioException catch (e) {
      throw NetworkException.fromDioError(e);
    }
  }

  Future<BlackSpotModel> getBlackSpotById(String id) async {
    try {
      final response = await _client.get(ApiConstants.blackSpotById(id));
      return BlackSpotModel.fromJson(normalizeJson(response.data));
    } on DioException catch (e) {
      throw NetworkException.fromDioError(e);
    }
  }

  Future<BlackSpotModel> createBlackSpot(
      Map<String, dynamic> data) async {
    try {
      final response =
          await _client.post(ApiConstants.blackSpots, data: data);
      return BlackSpotModel.fromJson(normalizeJson(response.data));
    } on DioException catch (e) {
      throw NetworkException.fromDioError(e);
    }
  }

  Future<BlackSpotModel> updateBlackSpot(
      String id, Map<String, dynamic> data) async {
    try {
      final response =
          await _client.put(ApiConstants.blackSpotById(id), data: data);
      return BlackSpotModel.fromJson(normalizeJson(response.data));
    } on DioException catch (e) {
      throw NetworkException.fromDioError(e);
    }
  }

  Future<void> deleteBlackSpot(String id) async {
    try {
      await _client.delete(ApiConstants.blackSpotById(id));
    } on DioException catch (e) {
      throw NetworkException.fromDioError(e);
    }
  }
}
