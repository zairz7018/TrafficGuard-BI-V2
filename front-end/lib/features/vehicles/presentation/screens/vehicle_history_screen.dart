import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../domain/providers/vehicles_provider.dart';
import '../../data/models/vehicle_model.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/widgets/loading_widget.dart';
import '../../../../shared/widgets/error_display_widget.dart';
import '../../../../shared/widgets/empty_state_widget.dart';

class VehicleHistoryScreen extends ConsumerWidget {
  final String id;
  const VehicleHistoryScreen({super.key, required this.id});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final historyAsync = ref.watch(vehicleHistoryProvider(id));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Historique'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => context.pop(),
        ),
      ),
      body: historyAsync.when(
        loading: () => const ShimmerList(),
        error: (e, _) => ErrorDisplayWidget(
          message: e.toString(),
          onRetry: () => ref.invalidate(vehicleHistoryProvider(id)),
        ),
        data: (history) {
          if (history.isEmpty) {
            return const EmptyStateWidget(
              icon: Icons.history_rounded,
              title: 'Aucun historique',
              subtitle: 'L\'historique de ce véhicule apparaîtra ici.',
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: history.length,
            itemBuilder: (_, i) {
              final isDark = Theme.of(context).brightness == Brightness.dark;
              final isLast = i == history.length - 1;
              return _HistoryItem(
                event: history[i],
                isDark: isDark,
                isLast: isLast,
              );
            },
          );
        },
      ),
    );
  }
}

class _HistoryItem extends StatelessWidget {
  final VehicleHistory event;
  final bool isDark;
  final bool isLast;
  const _HistoryItem(
      {required this.event, required this.isDark, required this.isLast});

  IconData get _icon {
    return switch (event.eventType) {
      'infraction' => Icons.gavel_rounded,
      'inspection' => Icons.search_rounded,
      'registration' => Icons.assignment_rounded,
      'alert' => Icons.notifications_active_rounded,
      _ => Icons.circle_rounded,
    };
  }

  Color get _color {
    return switch (event.eventType) {
      'infraction' => AppColors.danger,
      'alert' => AppColors.warning,
      'inspection' => AppColors.info,
      _ => AppColors.primary,
    };
  }

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 40,
            child: Column(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: _color.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(_icon, color: _color, size: 18),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      color: isDark
                          ? AppColors.dividerDark
                          : AppColors.dividerLight,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.cardDark : AppColors.cardLight,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                      color: isDark
                          ? AppColors.dividerDark
                          : AppColors.dividerLight),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(event.eventType.toUpperCase(),
                            style: TextStyle(
                              color: _color,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              fontFamily: 'Cairo',
                              letterSpacing: 0.5,
                            )),
                        Text(
                          DateFormatter.formatRelative(event.occurredAt),
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(event.description,
                        style: Theme.of(context).textTheme.bodyMedium),
                    if (event.location != null) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.location_on_outlined,
                              size: 12, color: AppColors.textMutedDark),
                          const SizedBox(width: 4),
                          Text(event.location!,
                              style: Theme.of(context).textTheme.labelSmall),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
