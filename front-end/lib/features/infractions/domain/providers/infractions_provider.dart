import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/infraction_model.dart';
import '../../data/services/infractions_api_service.dart';
import '../../../../shared/models/pagination_model.dart';

final infractionSearchProvider = StateProvider<String>((ref) => '');
final infractionSeverityFilterProvider = StateProvider<String?>((ref) => null);
final infractionStatusFilterProvider = StateProvider<String?>((ref) => null);
final infractionPageProvider = StateProvider<int>((ref) => 1);

final infractionsListProvider =
    FutureProvider<PaginatedResponse<InfractionModel>>((ref) async {
  final search = ref.watch(infractionSearchProvider);
  final severity = ref.watch(infractionSeverityFilterProvider);
  final status = ref.watch(infractionStatusFilterProvider);
  final page = ref.watch(infractionPageProvider);

  return ref.read(infractionsApiServiceProvider).getInfractions(
        page: page,
        search: search.isEmpty ? null : search,
        severity: severity,
        status: status,
      );
});

final infractionDetailProvider =
    FutureProvider.family<InfractionModel, String>((ref, id) async {
  return ref.read(infractionsApiServiceProvider).getInfractionById(id);
});

// State notifier for status update action
class InfractionStatusNotifier extends StateNotifier<AsyncValue<void>> {
  final InfractionsApiService _service;
  InfractionStatusNotifier(this._service) : super(const AsyncValue.data(null));

  Future<InfractionModel?> updateStatus(String id, String status) async {
    state = const AsyncValue.loading();
    try {
      final updated = await _service.updateStatus(id, status);
      state = const AsyncValue.data(null);
      return updated;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return null;
    }
  }
}

final infractionStatusProvider =
    StateNotifierProvider<InfractionStatusNotifier, AsyncValue<void>>((ref) {
  return InfractionStatusNotifier(ref.read(infractionsApiServiceProvider));
});
