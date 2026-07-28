import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/api_constants.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/network/network_exception.dart';
import '../../../../shared/models/pagination_model.dart';
import '../models/alert_model.dart';

final alertsApiServiceProvider = Provider<AlertsApiService>((ref) {
  return AlertsApiService(ref.read(dioClientProvider));
});

class AlertsApiService {
  final DioClient _client;
  AlertsApiService(this._client);

  Future<PaginatedResponse<AlertModel>> getAlerts({
    int page = AppConstants.defaultPage,
    int pageSize = AppConstants.defaultPageSize,
    String? status,
    String? severity,
  }) async {
    try {
      final response = await _client.get(
        ApiConstants.alerts,
        queryParameters: {
          'page': page,
          'page_size': pageSize,
          if (status != null) 'status': status,
          if (severity != null) 'severity': severity,
        },
      );
      final data = response.data;
      if (data is List) {
        final items = data.map((e) {
          try {
            return AlertModel.fromJson(_adapt(e));
          } catch (err) {
            debugPrint('=== ALERT PARSE ERROR ===');
            debugPrint('RAW: $e');
            debugPrint('ERROR: $err');
            rethrow;
          }
        }).toList();
        return PaginatedResponse<AlertModel>(
          items: items,
          total: items.length,
          page: page,
          pageSize: pageSize,
          totalPages: 1,
        );
      }
      return PaginatedResponse.fromJson(
        data as Map<String, dynamic>,
        (e) => AlertModel.fromJson(_adapt(e)),
      );
    } on DioException catch (e) {
      throw NetworkException.fromDioError(e);
    }
  }

  Future<AlertModel> getAlertById(String id) async {
    try {
      final response = await _client.get(ApiConstants.alertById(id));
      final data = response.data;
      if (data is List) {
        if (data.isEmpty) throw Exception('Alerte introuvable');
        return AlertModel.fromJson(_adapt(data.first));
      }
      return AlertModel.fromJson(_adapt(data));
    } on DioException catch (e) {
      throw NetworkException.fromDioError(e);
    }
  }

  Future<AlertModel> acknowledgeAlert(String id) async {
    try {
      final response = await _client.put(ApiConstants.acknowledgeAlert(id));
      return AlertModel.fromJson(_adapt(response.data));
    } on DioException catch (e) {
      throw NetworkException.fromDioError(e);
    }
  }

  static Map<String, dynamic> _adapt(dynamic raw) {
    final m = Map<String, dynamic>.from(raw as Map);
    debugPrint('=== ALERT RAW: $m');
    return {
      'id': m['id']?.toString() ?? '',
      'title': m['titre'] as String? ?? m['title'] as String? ?? m['type'] as String? ?? '',
      'message': m['message'] as String? ?? m['description'] as String? ?? '',
      'type': m['type'] as String? ?? '',
      'severity': m['gravite'] as String? ?? m['severity'] as String? ?? m['niveau'] as String? ?? 'medium',
      'status': m['statut'] as String? ?? m['status'] as String? ?? m['etat'] as String? ?? '',
      'createdAt': m['date_creation'] as String? ?? m['created_at'] as String? ?? m['createdAt'] as String? ?? DateTime.now().toIso8601String(),
      'vehiclePlate': m['plaque'] as String? ?? m['vehicle_plate'] as String? ?? m['vehiclePlate'] as String?,
      'location': m['localisation'] as String? ?? m['location'] as String?,
      'latitude': (m['latitude'] as num?)?.toDouble(),
      'longitude': (m['longitude'] as num?)?.toDouble(),
      'acknowledgedAt': m['date_lecture'] as String? ?? m['acknowledged_at'] as String?,
      'acknowledgedBy': m['lu_par'] as String? ?? m['acknowledged_by'] as String?,
      'resolvedBy': m['resolu_par'] as String? ?? m['resolved_by'] as String?,
      'resolvedAt': m['date_resolution'] as String? ?? m['resolved_at'] as String?,
    };
  }
}
