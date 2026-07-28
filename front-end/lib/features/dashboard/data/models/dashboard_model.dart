import 'package:freezed_annotation/freezed_annotation.dart';

part 'dashboard_model.freezed.dart';
part 'dashboard_model.g.dart';

@freezed
class DashboardStats with _$DashboardStats {
  const factory DashboardStats({
    @Default(0) int totalInfractions,
    @Default(0) int totalVehicles,
    @Default(0) int totalAlerts,
    @Default(0) int totalBlackSpots,
    @Default(0) int pendingAlerts,
    @Default(0) int todayInfractions,
    @Default(0) int activeVehicles,
    @Default(0) int resolvedAlerts,
    double? infractionsTrend,
    double? alertsTrend,
  }) = _DashboardStats;

  factory DashboardStats.fromJson(Map<String, dynamic> json) =>
      _$DashboardStatsFromJson(json);
}

@freezed
class RecentActivity with _$RecentActivity {
  const factory RecentActivity({
    required String id,
    required String type,
    required String title,
    required String description,
    required DateTime createdAt,
    String? icon,
    String? severity,
  }) = _RecentActivity;

  factory RecentActivity.fromJson(Map<String, dynamic> json) =>
      _$RecentActivityFromJson(json);
}

@freezed
class ChartDataPoint with _$ChartDataPoint {
  const factory ChartDataPoint({
    required String label,
    required double value,
    DateTime? date,
  }) = _ChartDataPoint;

  factory ChartDataPoint.fromJson(Map<String, dynamic> json) =>
      _$ChartDataPointFromJson(json);
}
