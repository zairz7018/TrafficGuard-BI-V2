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
import '../../../../shared/widgets/status_badge.dart';
import '../../../../shared/widgets/app_scaffold.dart';

class VehiclesListScreen extends ConsumerStatefulWidget {
  const VehiclesListScreen({super.key});

  @override
  ConsumerState<VehiclesListScreen> createState() => _VehiclesListScreenState();
}

class _VehiclesListScreenState extends ConsumerState<VehiclesListScreen> {
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vehiclesAsync = ref.watch(vehiclesListProvider);

    return MainScaffold(
      currentIndex: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Véhicules'),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(60),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: TextField(
                controller: _searchCtrl,
                decoration: InputDecoration(
                  hintText: 'Rechercher par plaque, marque...',
                  prefixIcon: const Icon(Icons.search_rounded, size: 20),
                  suffixIcon: _searchCtrl.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, size: 18),
                          onPressed: () {
                            _searchCtrl.clear();
                            ref.read(vehicleSearchProvider.notifier).state = '';
                          },
                        )
                      : null,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  isDense: true,
                ),
                onChanged: (v) =>
                    ref.read(vehicleSearchProvider.notifier).state = v,
              ),
            ),
          ),
        ),
        body: vehiclesAsync.when(
          loading: () => const ShimmerList(),
          error: (e, _) => ErrorDisplayWidget(
            message: e.toString(),
            onRetry: () => ref.invalidate(vehiclesListProvider),
          ),
          data: (page) {
            if (page.items.isEmpty) {
              return const EmptyStateWidget(
                icon: Icons.directions_car_rounded,
                title: 'Aucun véhicule trouvé',
                subtitle: 'Les véhicules enregistrés apparaîtront ici.',
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: page.items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, i) =>
                  _VehicleCard(vehicle: page.items[i]),
            );
          },
        ),
      ),
    );
  }
}

class _VehicleCard extends StatelessWidget {
  final VehicleModel vehicle;
  const _VehicleCard({required this.vehicle});

  String _vehicleSubtitle(VehicleModel v) {
    final parts = [
      if (v.brand.isNotEmpty) v.brand,
      if (v.model.isNotEmpty) v.model,
      if (v.type != null && v.type!.isNotEmpty) v.type!,
    ];
    return parts.isNotEmpty ? parts.join(' • ') : '—';
  }

  Color get _statusColor {
    return switch (vehicle.status.toLowerCase()) {
      'active' => AppColors.success,
      'suspended' => AppColors.warning,
      'stolen' => AppColors.danger,
      _ => AppColors.textMutedDark,
    };
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      onTap: () => context.go('/vehicles/${vehicle.id}'),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isDark ? AppColors.cardDark : AppColors.cardLight,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
              color: isDark ? AppColors.dividerDark : AppColors.dividerLight),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: _statusColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(Icons.directions_car_rounded,
                  color: _statusColor, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(vehicle.plate,
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700)),
                      const SizedBox(width: 8),
                      if (vehicle.status.isNotEmpty)
                        StatusBadge.fromStatus(vehicle.status),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _vehicleSubtitle(vehicle),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  if (vehicle.ownerName != null) ...[
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        const Icon(Icons.person_outline_rounded,
                            size: 12, color: AppColors.textMutedDark),
                        const SizedBox(width: 4),
                        Text(vehicle.ownerName!,
                            style: Theme.of(context).textTheme.labelSmall),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (vehicle.infractionCount > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.dangerLight,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${vehicle.infractionCount} infractions',
                      style: const TextStyle(
                        color: AppColors.danger,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        fontFamily: 'Cairo',
                      ),
                    ),
                  ),
                const SizedBox(height: 6),
                const Icon(Icons.chevron_right_rounded,
                    size: 20, color: AppColors.textMutedDark),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
