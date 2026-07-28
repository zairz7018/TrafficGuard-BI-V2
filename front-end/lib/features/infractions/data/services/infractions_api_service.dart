import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/api_constants.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/network/network_exception.dart';
import '../../../../shared/models/pagination_model.dart';
import '../models/infraction_model.dart';

final infractionsApiServiceProvider = Provider<InfractionsApiService>((ref) {
  return InfractionsApiService(ref.read(dioClientProvider));
});

class InfractionsApiService {
  final DioClient _client;
  InfractionsApiService(this._client);

  Future<PaginatedResponse<InfractionModel>> getInfractions({
    int page = AppConstants.defaultPage,
    int pageSize = AppConstants.defaultPageSize,
    String? search,
    String? severity,
    String? status,
  }) async {
    try {
      final response = await _client.get(
        ApiConstants.infractions,
        queryParameters: {
          'page': page,
          'page_size': pageSize,
          if (search != null && search.isNotEmpty) 'search': search,
          if (severity != null) 'severity': severity,
          if (status != null) 'status': status,
        },
      );
      final data = response.data;
      if (data is List) {
        final items = data
            .map((e) => InfractionModel.fromJson(_adapt(e)))
            .toList();
        return PaginatedResponse<InfractionModel>(
          items: items,
          total: items.length,
          page: page,
          pageSize: pageSize,
          totalPages: 1,
        );
      }
      return PaginatedResponse.fromJson(
        data as Map<String, dynamic>,
        (e) => InfractionModel.fromJson(_adapt(e)),
      );
    } on DioException catch (e) {
      throw NetworkException.fromDioError(e);
    }
  }

  Future<InfractionModel> updateStatus(String id, String status) async {
    try {
      final response = await _client.patch(
        ApiConstants.updateInfractionStatus(id),
        data: {'statut': status},
      );
      final data = response.data;
      if (data is List) return InfractionModel.fromJson(_adapt(data.first));
      return InfractionModel.fromJson(_adapt(data));
    } on DioException catch (e) {
      throw NetworkException.fromDioError(e);
    }
  }

  Future<InfractionModel> getInfractionById(String id) async {
    try {
      final response = await _client.get(ApiConstants.infractionById(id));
      final data = response.data;
      if (data is List) {
        if (data.isEmpty) throw Exception('Infraction introuvable');
        return InfractionModel.fromJson(_adapt(data.first));
      }
      return InfractionModel.fromJson(_adapt(data));
    } on DioException catch (e) {
      throw NetworkException.fromDioError(e);
    }
  }

  /// Converts a relative server path to a full URL.
  /// e.g. "captures\SPEED_VH-001_6.jpg" → "http://127.0.0.1:8000/captures/SPEED_VH-001_6.jpg"
  static String? _toImageUrl(String? path) {
    if (path == null || path.isEmpty) return null;
    final normalized = path.replaceAll('\\', '/');
    if (normalized.startsWith('http')) return normalized;
    return 'http://127.0.0.1:8000/$normalized';
  }

  /// Maps the backend field names to the InfractionModel field names.
  /// Backend schema: { id, type, date_heure, vitesse_detectee, image_capture,
  ///                   statut, vehicule: { id, plaque, type, marque } }
  static Map<String, dynamic> _adapt(dynamic raw) {
    final m = Map<String, dynamic>.from(raw as Map);
    final vehicule = m['vehicule'] as Map<String, dynamic>?;

    return {
      'id': m['id']?.toString() ?? '',
      'vehiclePlate': vehicule?['plaque'] as String? ?? '',
      'type': m['type'] as String? ?? '',
      // Backend has no severity field — derive from type or default to medium
      'severity': m['severity'] as String? ?? m['gravite'] as String? ?? 'medium',
      'status': m['statut'] as String? ?? m['status'] as String? ?? '',
      'detectedAt':
          m['date_heure'] as String? ??
          m['detectedAt'] as String? ??
          m['detected_at'] as String? ??
          DateTime.now().toIso8601String(),
      'location': m['location'] as String? ?? m['localisation'] as String?,
      'latitude': (m['latitude'] as num?)?.toDouble(),
      'longitude': (m['longitude'] as num?)?.toDouble(),
      'imageUrl': _toImageUrl(m['image_capture'] as String? ?? m['imageUrl'] as String?),
      'videoId': m['videoId']?.toString() ?? m['video_id']?.toString(),
      'description': m['description'] as String?,
      'agentId': m['agentId']?.toString() ?? m['agent_id']?.toString(),
      'agentName': m['agentName'] as String? ?? m['agent_name'] as String?,
      // Store detected speed in fineAmount for display purposes
      'fineAmount': (m['vitesse_detectee'] as num?)?.toDouble() ??
          (m['fineAmount'] as num?)?.toDouble(),
      'processedAt':
          m['processedAt'] as String? ?? m['processed_at'] as String?,
    };
  }
}
