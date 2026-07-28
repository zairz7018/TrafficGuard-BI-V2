import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../domain/providers/vehicles_provider.dart';
import '../../data/models/vehicle_model.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/widgets/loading_widget.dart';
import '../../../../shared/widgets/error_display_widget.dart';
import '../../../../shared/widgets/status_badge.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../infractions/data/models/infraction_model.dart';

class VehicleDetailScreen extends ConsumerWidget {
  final String id;
  const VehicleDetailScreen({super.key, required this.id});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vehicleAsync = ref.watch(vehicleDetailProvider(id));
    return Scaffold(
      appBar: AppBar(
        title: const Text('Détail véhicule'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => context.pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.history_rounded),
            tooltip: 'Historique',
            onPressed: () => context.go('/vehicles/$id/history'),
          ),
        ],
      ),
      body: vehicleAsync.when(
        loading: () => const FullScreenLoading(),
        error: (e, _) => ErrorDisplayWidget(
          message: e.toString(),
          onRetry: () => ref.invalidate(vehicleDetailProvider(id)),
        ),
        data: (vehicle) => _VehicleDetailView(vehicle: vehicle, vehicleId: id),
      ),
    );
  }
}

class _VehicleDetailView extends ConsumerWidget {
  final VehicleModel vehicle;
  final String vehicleId;
  const _VehicleDetailView({required this.vehicle, required this.vehicleId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final infractionsAsync = ref.watch(vehicleInfractionsProvider(vehicleId));

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Vehicle header
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: AppColors.primaryGradient,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(Icons.directions_car_rounded,
                      color: Colors.white, size: 36),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        vehicle.plate,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                          fontFamily: 'Cairo',
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        [vehicle.brand, vehicle.model]
                            .where((s) => s.isNotEmpty)
                            .join(' ')
                            .trim()
                            .isNotEmpty
                            ? '${vehicle.brand} ${vehicle.model}'.trim()
                            : vehicle.type ?? '',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.85),
                          fontSize: 15,
                          fontFamily: 'Cairo',
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (vehicle.status.isNotEmpty)
                        StatusBadge.fromStatus(vehicle.status),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Stats row: infractions count + dernière infraction date
          infractionsAsync.when(
            loading: () => const ShimmerCard(height: 80),
            error: (_, __) => _StatsRow(
              infractionCount: 0,
              lastInfractionDate: null,
            ),
            data: (infractions) => _StatsRow(
              infractionCount: infractions.length,
              lastInfractionDate: infractions.isNotEmpty
                  ? infractions
                      .map((i) => i.detectedAt)
                      .reduce((a, b) => a.isAfter(b) ? a : b)
                  : null,
            ),
          ),
          const SizedBox(height: 20),

          // Vehicle info
          Text('Informations véhicule',
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 10),
          _InfoCard(
            isDark: isDark,
            rows: [
              if (vehicle.brand.isNotEmpty) ('Marque', vehicle.brand),
              if (vehicle.model.isNotEmpty) ('Modèle', vehicle.model),
              if (vehicle.color.isNotEmpty) ('Couleur', vehicle.color),
              if (vehicle.type != null && vehicle.type!.isNotEmpty)
                ('Type', vehicle.type!),
              if (vehicle.registrationNumber != null)
                ('N° immatriculation', vehicle.registrationNumber!),
            ],
          ),
          const SizedBox(height: 20),

          // Owner info
          if (vehicle.ownerName != null) ...[
            Text('Propriétaire',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 10),
            _InfoCard(
              isDark: isDark,
              rows: [
                ('Nom', vehicle.ownerName!),
                if (vehicle.ownerPhone != null)
                  ('Téléphone', vehicle.ownerPhone!),
                if (vehicle.ownerNationalId != null)
                  ('CIN', vehicle.ownerNationalId!),
              ],
            ),
            const SizedBox(height: 20),
          ],

          // Infractions list
          infractionsAsync.when(
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
            data: (infractions) {
              if (infractions.isEmpty) return const SizedBox.shrink();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Infractions liées',
                      style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 10),
                  ...infractions.map((infraction) =>
                      _InfractionTile(infraction: infraction, isDark: isDark)),
                  const SizedBox(height: 20),
                ],
              );
            },
          ),

          AppButton(
            label: "Voir l'historique complet",
            variant: AppButtonVariant.outline,
            icon: Icons.history_rounded,
            onPressed: () => context.go('/vehicles/$vehicleId/history'),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}

class _StatsRow extends StatelessWidget {
  final int infractionCount;
  final DateTime? lastInfractionDate;
  const _StatsRow({required this.infractionCount, required this.lastInfractionDate});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _StatChip(
            label: 'Infractions',
            value: infractionCount.toString(),
            color: infractionCount > 0 ? AppColors.danger : AppColors.textMutedDark,
            icon: Icons.gavel_rounded,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _StatChip(
            label: 'Dernière infraction',
            value: lastInfractionDate != null
                ? DateFormatter.formatDate(lastInfractionDate!)
                : '—',
            color: AppColors.info,
            icon: Icons.calendar_today_rounded,
          ),
        ),
      ],
    );
  }
}

class _InfractionTile extends StatelessWidget {
  final InfractionModel infraction;
  final bool isDark;
  const _InfractionTile({required this.infraction, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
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
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.warning.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.gavel_rounded,
                color: AppColors.warning, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(infraction.type,
                    style: Theme.of(context)
                        .textTheme
                        .titleSmall
                        ?.copyWith(fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(
                  DateFormatter.formatDateTime(infraction.detectedAt),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          StatusBadge.fromStatus(
            infraction.status.isNotEmpty ? infraction.status : 'PENDING',
          ),
        ],
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final IconData icon;
  const _StatChip({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(value,
                    style: Theme.of(context)
                        .textTheme
                        .titleLarge
                        ?.copyWith(color: color),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
                Text(label,
                    style: Theme.of(context).textTheme.labelSmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final bool isDark;
  final List<(String, String)> rows;
  const _InfoCard({required this.isDark, required this.rows});

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) return const SizedBox.shrink();
    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : AppColors.cardLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color: isDark ? AppColors.dividerDark : AppColors.dividerLight),
      ),
      child: Column(
        children: rows.indexed.map((entry) {
          final (i, row) = entry;
          return Column(
            children: [
              if (i > 0)
                const Divider(height: 1, indent: 16, endIndent: 16),
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(row.$1,
                        style: Theme.of(context).textTheme.bodySmall),
                    Text(row.$2,
                        style: Theme.of(context).textTheme.titleSmall),
                  ],
                ),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }
}
