import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/network/network_exception.dart';
import '../models/dashboard_model.dart';

final dashboardApiServiceProvider = Provider<DashboardApiService>((ref) {
  return DashboardApiService(ref.read(dioClientProvider));
});

class DashboardApiService {
  final DioClient _client;
  DashboardApiService(this._client);

  Future<DashboardStats> getStats() async {
    try {
      final response = await _client.get(ApiConstants.dashboardStats);
      return DashboardStats.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw NetworkException.fromDioError(e);
    }
  }

  Future<List<RecentActivity>> getActivities({int limit = 10}) async {
    try {
      final response = await _client.get(
        ApiConstants.dashboardActivities,
        queryParameters: {'limit': limit},
      );
      final list = response.data as List<dynamic>;
      return list
          .map((e) => RecentActivity.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw NetworkException.fromDioError(e);
    }
  }

  Future<List<ChartDataPoint>> getChartData({String period = '7d'}) async {
    try {
      final response = await _client.get(
        ApiConstants.dashboardChartData,
        queryParameters: {'period': period},
      );
      final list = response.data as List<dynamic>;
      return list
          .map((e) => ChartDataPoint.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw NetworkException.fromDioError(e);
    }
  }
}
