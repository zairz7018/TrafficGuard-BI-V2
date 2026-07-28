import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/api_constants.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/network/network_exception.dart';
import '../../../../shared/models/pagination_model.dart';
import '../../../infractions/data/models/infraction_model.dart';
import '../models/vehicle_model.dart';

final vehiclesApiServiceProvider = Provider<VehiclesApiService>((ref) {
  return VehiclesApiService(ref.read(dioClientProvider));
});

class VehiclesApiService {
  final DioClient _client;
  VehiclesApiService(this._client);

  Future<PaginatedResponse<VehicleModel>> getVehicles({
    int page = AppConstants.defaultPage,
    int pageSize = AppConstants.defaultPageSize,
    String? search,
    String? status,
  }) async {
    try {
      final response = await _client.get(
        ApiConstants.vehicles,
        queryParameters: {
          'page': page,
          'page_size': pageSize,
          if (search != null && search.isNotEmpty) 'search': search,
          if (status != null) 'status': status,
        },
      );
      final data = response.data;
      if (data is List) {
        final items = data
            .map((e) => VehicleModel.fromJson(_adaptVehicle(e)))
            .toList();
        return PaginatedResponse<VehicleModel>(
          items: items,
          total: items.length,
          page: page,
          pageSize: pageSize,
          totalPages: 1,
        );
      }
      return PaginatedResponse.fromJson(
        data as Map<String, dynamic>,
        (e) => VehicleModel.fromJson(_adaptVehicle(e)),
      );
    } on DioException catch (e) {
      throw NetworkException.fromDioError(e);
    }
  }

  /// GET /api/vehicules/{id}/historique returns the infractions list for that vehicle
  Future<List<InfractionModel>> getVehicleInfractions(String vehicleId) async {
    try {
      final response = await _client.get(ApiConstants.vehicleHistory(vehicleId));
      final data = response.data;
      final list = data is List ? data : [data];
      return list
          .map((e) => InfractionModel.fromJson(_adaptInfraction(e)))
          .toList();
    } on DioException catch (e) {
      throw NetworkException.fromDioError(e);
    }
  }

  Future<List<VehicleHistory>> getVehicleHistory(String id) async {
    try {
      final response = await _client.get(ApiConstants.vehicleHistory(id));
      final list = response.data as List<dynamic>;
      return list
          .map((e) => VehicleHistory.fromJson(_adaptHistory(e)))
          .toList();
    } on DioException catch (e) {
      throw NetworkException.fromDioError(e);
    }
  }

  /// Backend vehicle: { id, plaque, type, marque }
  static Map<String, dynamic> _adaptVehicle(dynamic raw) {
    final m = Map<String, dynamic>.from(raw as Map);
    return {
      'id': m['id']?.toString() ?? '',
      'plate': m['plaque'] as String? ?? m['plate'] as String? ?? '',
      'brand': m['marque'] as String? ?? m['brand'] as String? ?? '',
      'model': m['modele'] as String? ?? m['model'] as String? ?? '',
      'color': m['couleur'] as String? ?? m['color'] as String? ?? '',
      'year': m['annee'] as int? ?? m['year'] as int? ?? 0,
      'status': m['statut'] as String? ?? m['status'] as String? ?? '',
      'type': m['type'] as String?,
      'ownerName': m['proprietaire'] as String? ?? m['owner_name'] as String?,
      'ownerPhone': m['telephone'] as String? ?? m['owner_phone'] as String?,
      'ownerNationalId': m['owner_national_id'] as String?,
      'registrationNumber': m['immatriculation'] as String? ?? m['registration_number'] as String?,
      'registrationExpiry': m['expiry_registration'] as String? ?? m['registration_expiry'] as String?,
      'insuranceExpiry': m['expiry_insurance'] as String? ?? m['insurance_expiry'] as String?,
      'infractionCount': m['nombre_infractions'] as int? ?? m['infraction_count'] as int? ?? m['infractionCount'] as int? ?? 0,
      'lastSeenAt': m['derniere_vue'] as String? ?? m['last_seen_at'] as String?,
      'lastLocation': m['derniere_localisation'] as String? ?? m['last_location'] as String?,
    };
  }

  /// Backend infraction: { id, type, date_heure, vitesse_detectee, image_capture, statut, vehicule }
  static Map<String, dynamic> _adaptInfraction(dynamic raw) {
    final m = Map<String, dynamic>.from(raw as Map);
    final vehicule = m['vehicule'] as Map<String, dynamic>?;
    return {
      'id': m['id']?.toString() ?? '',
      'vehiclePlate': vehicule?['plaque'] as String? ?? '',
      'type': m['type'] as String? ?? '',
      'severity': m['severity'] as String? ?? m['gravite'] as String? ?? 'medium',
      'status': m['statut'] as String? ?? m['status'] as String? ?? '',
      'detectedAt': m['date_heure'] as String? ?? m['detected_at'] as String? ?? DateTime.now().toIso8601String(),
      'location': m['location'] as String? ?? m['localisation'] as String?,
      'latitude': (m['latitude'] as num?)?.toDouble(),
      'longitude': (m['longitude'] as num?)?.toDouble(),
      'imageUrl': _toImageUrl(m['image_capture'] as String? ?? m['imageUrl'] as String?),
      'videoId': m['videoId']?.toString() ?? m['video_id']?.toString(),
      'description': m['description'] as String?,
      'agentId': m['agentId']?.toString() ?? m['agent_id']?.toString(),
      'agentName': m['agentName'] as String? ?? m['agent_name'] as String?,
      'fineAmount': (m['vitesse_detectee'] as num?)?.toDouble() ?? (m['fineAmount'] as num?)?.toDouble(),
      'processedAt': m['processedAt'] as String? ?? m['processed_at'] as String?,
    };
  }

  static String? _toImageUrl(String? path) {
    if (path == null || path.isEmpty) return null;
    final normalized = path.replaceAll('\\', '/');
    if (normalized.startsWith('http')) return normalized;
    return 'http://127.0.0.1:8000/$normalized';
  }

  static Map<String, dynamic> _adaptHistory(dynamic raw) {
    final m = Map<String, dynamic>.from(raw as Map);
    return {
      'id': m['id']?.toString() ?? '',
      'vehicleId': m['vehicule_id']?.toString() ?? m['vehicleId']?.toString() ?? '',
      'eventType': m['type_evenement'] as String? ?? m['event_type'] as String? ?? m['eventType'] as String? ?? '',
      'description': m['description'] as String? ?? '',
      'occurredAt': m['date_evenement'] as String? ?? m['occurred_at'] as String? ?? m['occurredAt'] as String? ?? DateTime.now().toIso8601String(),
      'location': m['localisation'] as String? ?? m['location'] as String?,
      'agentId': m['agent_id']?.toString() ?? m['agentId']?.toString(),
    };
  }
}
