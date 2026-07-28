import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../domain/providers/black_spots_provider.dart';
import '../../data/models/black_spot_model.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/widgets/loading_widget.dart';
import '../../../../shared/widgets/error_display_widget.dart';
import '../../../../shared/widgets/empty_state_widget.dart';
import '../../../../shared/widgets/status_badge.dart';
import '../../../../shared/widgets/app_scaffold.dart';

class BlackSpotsListScreen extends ConsumerStatefulWidget {
  const BlackSpotsListScreen({super.key});

  @override
  ConsumerState<BlackSpotsListScreen> createState() =>
      _BlackSpotsListScreenState();
}

class _BlackSpotsListScreenState
    extends ConsumerState<BlackSpotsListScreen> {
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final blackSpotsAsync = ref.watch(blackSpotsListProvider);
    final isMapView = ref.watch(blackSpotViewModeProvider);

    return MainScaffold(
      currentIndex: 4,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Points noirs'),
          actions: [
            IconButton(
              icon: Icon(isMapView
                  ? Icons.list_rounded
                  : Icons.map_rounded),
              onPressed: () => ref
                  .read(blackSpotViewModeProvider.notifier)
                  .state = !isMapView,
            ),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(60),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: TextField(
                controller: _searchCtrl,
                decoration: InputDecoration(
                  hintText: 'Rechercher...',
                  prefixIcon: const Icon(Icons.search_rounded, size: 20),
                  suffixIcon: _searchCtrl.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, size: 18),
                          onPressed: () {
                            _searchCtrl.clear();
                            ref
                                .read(blackSpotSearchProvider.notifier)
                                .state = '';
                          },
                        )
                      : null,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  isDense: true,
                ),
                onChanged: (v) =>
                    ref.read(blackSpotSearchProvider.notifier).state = v,
              ),
            ),
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => context.go('/black-spots/create'),
          icon: const Icon(Icons.add_location_alt_rounded),
          label: const Text('Nouveau', style: TextStyle(fontFamily: 'Cairo')),
        ),
        body: isMapView
            ? _MapView(asyncData: blackSpotsAsync)
            : blackSpotsAsync.when(
                loading: () => const ShimmerList(),
                error: (e, _) => ErrorDisplayWidget(
                  message: e.toString(),
                  onRetry: () => ref.invalidate(blackSpotsListProvider),
                ),
                data: (page) {
                  if (page.items.isEmpty) {
                    return EmptyStateWidget(
                      icon: Icons.location_off_rounded,
                      title: 'Aucun point noir',
                      subtitle:
                          'Les zones à risque identifiées apparaîtront ici.',
                      actionLabel: 'Ajouter',
                      onAction: () => context.go('/black-spots/create'),
                    );
                  }
                  return Column(
                    children: [
                      _RiskFilterBar(),
                      Expanded(
                        child: ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: page.items.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 10),
                          itemBuilder: (_, i) =>
                              _BlackSpotCard(spot: page.items[i]),
                        ),
                      ),
                    ],
                  );
                },
              ),
      ),
    );
  }
}

class _RiskFilterBar extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final risk = ref.watch(blackSpotRiskFilterProvider);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Row(
        children: [null, 'high', 'medium', 'low'].map((r) {
          final label =
              r == null ? 'Tous' : r[0].toUpperCase() + r.substring(1);
          final selected = risk == r;
          final color = r == null
              ? AppColors.primary
              : r == 'high'
                  ? AppColors.danger
                  : r == 'medium'
                      ? AppColors.warning
                      : AppColors.info;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () =>
                  ref.read(blackSpotRiskFilterProvider.notifier).state = r,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color:
                      selected ? color : color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                      color: selected
                          ? color
                          : color.withValues(alpha: 0.3)),
                ),
                child: Text(
                  label,
                  style: TextStyle(
                    color: selected ? Colors.white : color,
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

class _BlackSpotCard extends StatelessWidget {
  final BlackSpotModel spot;
  const _BlackSpotCard({required this.spot});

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
    return InkWell(
      onTap: () => context.go('/black-spots/${spot.id}'),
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
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: _riskColor.withValues(alpha: 0.1),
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
                      style: Theme.of(context).textTheme.titleMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 4),
                  if (spot.address != null)
                    Text(spot.address!,
                        style: Theme.of(context).textTheme.bodySmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      StatusBadge(
                          label: spot.riskLevel.toUpperCase(),
                          style: spot.riskLevel == 'high'
                              ? BadgeStyle.danger
                              : spot.riskLevel == 'medium'
                                  ? BadgeStyle.warning
                                  : BadgeStyle.info),
                      if (spot.accidentCount != null) ...[
                        const SizedBox(width: 8),
                        Text('${spot.accidentCount} accidents',
                            style: Theme.of(context).textTheme.labelSmall),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded,
                size: 20, color: AppColors.textMutedDark),
          ],
        ),
      ),
    );
  }
}

class _MapView extends ConsumerWidget {
  final AsyncValue asyncData;
  const _MapView({required this.asyncData});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return asyncData.when(
      loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.primary)),
      error: (e, _) => ErrorDisplayWidget(message: e.toString()),
      data: (page) {
        final spots = (page as dynamic).items as List<BlackSpotModel>;
        final markers = spots.map((spot) {
          final color = spot.riskLevel == 'high'
              ? BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed)
              : spot.riskLevel == 'medium'
                  ? BitmapDescriptor.defaultMarkerWithHue(
                      BitmapDescriptor.hueOrange)
                  : BitmapDescriptor.defaultMarkerWithHue(
                      BitmapDescriptor.hueBlue);
          return Marker(
            markerId: MarkerId(spot.id),
            position: LatLng(spot.latitude, spot.longitude),
            infoWindow: InfoWindow(
              title: spot.name,
              snippet: spot.riskLevel,
              onTap: () => context.go('/black-spots/${spot.id}'),
            ),
            icon: color,
          );
        }).toSet();

        const center = LatLng(36.7372, 3.0868); // Algiers default
        return GoogleMap(
          initialCameraPosition: const CameraPosition(target: center, zoom: 9),
          markers: markers,
          mapType: MapType.normal,
          myLocationButtonEnabled: false,
          zoomControlsEnabled: false,
        );
      },
    );
  }
}
