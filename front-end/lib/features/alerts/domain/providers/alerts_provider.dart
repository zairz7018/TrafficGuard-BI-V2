import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/alert_model.dart';
import '../../data/services/alerts_api_service.dart';
import '../../../../shared/models/pagination_model.dart';

final alertStatusFilterProvider = StateProvider<String?>((ref) => null);
final alertSeverityFilterProvider = StateProvider<String?>((ref) => null);

final alertsListProvider =
    FutureProvider<PaginatedResponse<AlertModel>>((ref) async {
  final status = ref.watch(alertStatusFilterProvider);
  final severity = ref.watch(alertSeverityFilterProvider);
  return ref.read(alertsApiServiceProvider).getAlerts(
        status: status,
        severity: severity,
      );
});

final alertDetailProvider =
    FutureProvider.family<AlertModel, String>((ref, id) async {
  return ref.read(alertsApiServiceProvider).getAlertById(id);
});
