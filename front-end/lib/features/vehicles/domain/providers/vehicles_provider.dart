import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/vehicle_model.dart';
import '../../data/services/vehicles_api_service.dart';
import '../../../infractions/data/models/infraction_model.dart';
import '../../../../shared/models/pagination_model.dart';

final vehicleSearchProvider = StateProvider<String>((ref) => '');
final vehicleStatusFilterProvider = StateProvider<String?>((ref) => null);

final vehiclesListProvider =
    FutureProvider<PaginatedResponse<VehicleModel>>((ref) async {
  final search = ref.watch(vehicleSearchProvider);
  final status = ref.watch(vehicleStatusFilterProvider);
  return ref.read(vehiclesApiServiceProvider).getVehicles(
        search: search.isEmpty ? null : search,
        status: status,
      );
});

// Uses the already-loaded list — no extra API call for vehicle info
final vehicleDetailProvider =
    FutureProvider.family<VehicleModel, String>((ref, id) async {
  final list = await ref.watch(vehiclesListProvider.future);
  try {
    return list.items.firstWhere((v) => v.id == id);
  } catch (_) {
    // Fallback: reload the list and try again
    final reloaded = await ref.read(vehiclesApiServiceProvider).getVehicles();
    return reloaded.items.firstWhere(
      (v) => v.id == id,
      orElse: () => throw Exception('Véhicule introuvable'),
    );
  }
});

// GET /api/vehicles/{id} returns the infractions for that vehicle
final vehicleInfractionsProvider =
    FutureProvider.family<List<InfractionModel>, String>((ref, vehicleId) async {
  return ref
      .read(vehiclesApiServiceProvider)
      .getVehicleInfractions(vehicleId);
});

final vehicleHistoryProvider =
    FutureProvider.family<List<VehicleHistory>, String>((ref, id) async {
  return ref.read(vehiclesApiServiceProvider).getVehicleHistory(id);
});
