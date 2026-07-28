import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../domain/providers/alerts_provider.dart';
import '../../data/models/alert_model.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/widgets/loading_widget.dart';
import '../../../../shared/widgets/error_display_widget.dart';
import '../../../../shared/widgets/empty_state_widget.dart';
import '../../../../shared/widgets/status_badge.dart';
import '../../../../shared/widgets/app_scaffold.dart';

class AlertsListScreen extends ConsumerWidget {
  const AlertsListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alertsAsync = ref.watch(alertsListProvider);

    return MainScaffold(
      currentIndex: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Alertes'),
          actions: [
            Consumer(builder: (_, ref, __) {
              final pending = ref.watch(alertsListProvider).maybeWhen(
                    data: (p) => p.items
                        .where((a) => a.status == 'pending')
                        .length,
                    orElse: () => 0,
                  );
              return Stack(
                alignment: Alignment.center,
                children: [
                  const IconButton(
                    icon: Icon(Icons.filter_list_rounded),
                    onPressed: null,
                  ),
                  if (pending > 0)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Container(
                        width: 16,
                        height: 16,
                        decoration: const BoxDecoration(
                          color: AppColors.danger,
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Text(
                            '$pending',
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ),
                ],
              );
            }),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(48),
            child: _StatusTabs(),
          ),
        ),
        body: alertsAsync.when(
          loading: () => const ShimmerList(),
          error: (e, _) => ErrorDisplayWidget(
            message: e.toString(),
            onRetry: () => ref.invalidate(alertsListProvider),
          ),
          data: (page) {
            if (page.items.isEmpty) {
              return const EmptyStateWidget(
                icon: Icons.notifications_off_rounded,
                title: 'Aucune alerte',
                subtitle: 'Toutes les alertes apparaîtront ici.',
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: page.items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, i) => _AlertCard(alert: page.items[i]),
            );
          },
        ),
      ),
    );
  }
}

class _StatusTabs extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(alertStatusFilterProvider);
    final tabs = [
      (null, 'Toutes'),
      ('pending', 'En attente'),
      ('acknowledged', 'Vues'),
      ('resolved', 'Résolues'),
    ];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: tabs.map((t) {
          final selected = status == t.$1;
          return Padding(
            padding: const EdgeInsets.only(right: 8, bottom: 8),
            child: GestureDetector(
              onTap: () =>
                  ref.read(alertStatusFilterProvider.notifier).state = t.$1,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: selected
                      ? AppColors.primary
                      : AppColors.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  t.$2,
                  style: TextStyle(
                    color: selected
                        ? Colors.white
                        : AppColors.primary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    fontFamily: 'Cairo',
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _AlertCard extends StatelessWidget {
  final AlertModel alert;
  const _AlertCard({required this.alert});

  Color get _severityColor {
    return switch (alert.severity.toLowerCase()) {
      'critical' || 'high' => AppColors.danger,
      'medium' => AppColors.warning,
      _ => AppColors.info,
    };
  }

  IconData get _typeIcon {
    return switch (alert.type.toLowerCase()) {
      'speeding' => Icons.speed_rounded,
      'accident' => Icons.car_crash_rounded,
      'black_spot' => Icons.location_on_rounded,
      'vehicle' => Icons.directions_car_rounded,
      _ => Icons.notifications_active_rounded,
    };
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isPending = alert.status == 'pending';

    return InkWell(
      onTap: () => context.go('/alerts/${alert.id}'),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isDark ? AppColors.cardDark : AppColors.cardLight,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isPending
                ? _severityColor.withValues(alpha: 0.4)
                : isDark
                    ? AppColors.dividerDark
                    : AppColors.dividerLight,
            width: isPending ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: _severityColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(_typeIcon, color: _severityColor, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (isPending)
                        Container(
                          width: 8,
                          height: 8,
                          margin: const EdgeInsets.only(right: 6),
                          decoration: BoxDecoration(
                            color: _severityColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                      Expanded(
                        child: Text(
                          alert.title,
                          style: Theme.of(context).textTheme.titleMedium,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    alert.message,
                    style: Theme.of(context).textTheme.bodySmall,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                StatusBadge.fromStatus(alert.status),
                const SizedBox(height: 6),
                Text(
                  DateFormatter.formatRelative(alert.createdAt),
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
