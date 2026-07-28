import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/black_spot_model.dart';
import '../../data/services/black_spots_api_service.dart';
import '../../../../shared/models/pagination_model.dart';

final blackSpotRiskFilterProvider = StateProvider<String?>((ref) => null);
final blackSpotSearchProvider = StateProvider<String>((ref) => '');
final blackSpotViewModeProvider = StateProvider<bool>((ref) => false); // false=list, true=map

final blackSpotsListProvider =
    FutureProvider<PaginatedResponse<BlackSpotModel>>((ref) async {
  final risk = ref.watch(blackSpotRiskFilterProvider);
  final search = ref.watch(blackSpotSearchProvider);
  return ref.read(blackSpotsApiServiceProvider).getBlackSpots(
        riskLevel: risk,
        search: search.isEmpty ? null : search,
      );
});

final blackSpotDetailProvider =
    FutureProvider.family<BlackSpotModel, String>((ref, id) async {
  return ref.read(blackSpotsApiServiceProvider).getBlackSpotById(id);
});
