import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/dashboard_model.dart';
import '../../data/services/dashboard_api_service.dart';

final dashboardStatsProvider = FutureProvider<DashboardStats>((ref) async {
  return ref.read(dashboardApiServiceProvider).getStats();
});

final recentActivitiesProvider =
    FutureProvider<List<RecentActivity>>((ref) async {
  return ref.read(dashboardApiServiceProvider).getActivities();
});

final chartDataProvider =
    FutureProvider.family<List<ChartDataPoint>, String>((ref, period) async {
  return ref.read(dashboardApiServiceProvider).getChartData(period: period);
});

final selectedChartPeriodProvider = StateProvider<String>((ref) => '7d');
