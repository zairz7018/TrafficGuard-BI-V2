import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../domain/providers/black_spots_provider.dart';
import '../../data/models/black_spot_model.dart';
import '../../data/services/black_spots_api_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/widgets/loading_widget.dart';
import '../../../../shared/widgets/error_display_widget.dart';
import '../../../../shared/widgets/status_badge.dart';
import '../../../../shared/widgets/app_button.dart';

class BlackSpotDetailScreen extends ConsumerWidget {
  final String id;
  const BlackSpotDetailScreen({super.key, required this.id});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final spotAsync = ref.watch(blackSpotDetailProvider(id));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Point noir'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => context.pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_rounded),
            onPressed: () => context.go('/black-spots/$id/edit'),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline_rounded),
            onPressed: () => _confirmDelete(context, ref),
          ),
        ],
      ),
      body: spotAsync.when(
        loading: () => const FullScreenLoading(),
        error: (e, _) => ErrorDisplayWidget(
          message: e.toString(),
          onRetry: () => ref.invalidate(blackSpotDetailProvider(id)),
        ),
        data: (spot) => _BlackSpotDetailView(spot: spot),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Supprimer'),
        content: const Text('Êtes-vous sûr de vouloir supprimer ce point noir ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      try {
        await ref.read(blackSpotsApiServiceProvider).deleteBlackSpot(id);
        ref.invalidate(blackSpotsListProvider);
        if (context.mounted) context.go('/black-spots');
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(e.toString()), backgroundColor: AppColors.danger),
          );
        }
      }
    }
  }
}

class _BlackSpotDetailView extends StatelessWidget {
  final BlackSpotModel spot;
  const _BlackSpotDetailView({required this.spot});

  Color get _riskColor {
    return switch (spot.riskLevel.toLowerCase()) {
      'high' => AppColors.danger,
      'medium' => AppColors.warning,
      _ => AppColors.info,
    };
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Map preview
          SizedBox(
            height: 220,
            child: GoogleMap(
              initialCameraPosition: CameraPosition(
                target: LatLng(spot.latitude, spot.longitude),
                zoom: 14,
              ),
              markers: {
                Marker(
                  markerId: MarkerId(spot.id),
                  position: LatLng(spot.latitude, spot.longitude),
                  infoWindow: InfoWindow(title: spot.name),
                ),
              },
              zoomControlsEnabled: false,
              myLocationButtonEnabled: false,
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: _riskColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(Icons.location_on_rounded,
                          color: _riskColor, size: 26),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(spot.name,
                              style: Theme.of(context).textTheme.headlineSmall),
                          const SizedBox(height: 4),
                          StatusBadge(
                              label: 'Risque ${spot.riskLevel}',
                              style: spot.riskLevel == 'high'
                                  ? BadgeStyle.danger
                                  : spot.riskLevel == 'medium'
                                      ? BadgeStyle.warning
                                      : BadgeStyle.info),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                if (spot.description != null)
                  Text(spot.description!,
                      style: Theme.of(context).textTheme.bodyMedium),

                const SizedBox(height: 20),

                // Stats
                Row(
                  children: [
                    if (spot.accidentCount != null)
                      Expanded(
                        child: _StatBox(
                          label: 'Accidents',
                          value: spot.accidentCount.toString(),
                          color: AppColors.danger,
                          icon: Icons.car_crash_rounded,
                        ),
                      ),
                    if (spot.accidentCount != null && spot.infractionCount != null)
                      const SizedBox(width: 10),
                    if (spot.infractionCount != null)
                      Expanded(
                        child: _StatBox(
                          label: 'Infractions',
                          value: spot.infractionCount.toString(),
                          color: AppColors.warning,
                          icon: Icons.gavel_rounded,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 20),

                // Details
                Text('Détails', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 12),
                Container(
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.cardDark : AppColors.cardLight,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: isDark
                            ? AppColors.dividerDark
                            : AppColors.dividerLight),
                  ),
                  child: Column(
                    children: [
                      if (spot.address != null)
                        _DetailItem('Adresse', spot.address!),
                      if (spot.roadType != null) ...[
                        const Divider(height: 1),
                        _DetailItem('Type de route', spot.roadType!),
                      ],
                      if (spot.causeDescription != null) ...[
                        const Divider(height: 1),
                        _DetailItem('Cause principale',
                            spot.causeDescription!),
                      ],
                      if (spot.recommendedAction != null) ...[
                        const Divider(height: 1),
                        _DetailItem(
                            'Action recommandée', spot.recommendedAction!),
                      ],
                      if (spot.createdAt != null) ...[
                        const Divider(height: 1),
                        _DetailItem('Créé le',
                            DateFormatter.formatDate(spot.createdAt!)),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                AppButton(
                  label: 'Modifier',
                  variant: AppButtonVariant.outline,
                  icon: Icons.edit_rounded,
                  onPressed: () =>
                      context.go('/black-spots/${spot.id}/edit'),
                ),
                const SizedBox(height: 32),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final IconData icon;
  const _StatBox(
      {required this.label,
      required this.value,
      required this.color,
      required this.icon});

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
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value,
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(color: color)),
              Text(label, style: Theme.of(context).textTheme.labelSmall),
            ],
          ),
        ],
      ),
    );
  }
}

class _DetailItem extends StatelessWidget {
  final String label;
  final String value;
  const _DetailItem(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.labelSmall),
          const SizedBox(height: 4),
          Text(value, style: Theme.of(context).textTheme.bodyMedium),
        ],
      ),
    );
  }
}
