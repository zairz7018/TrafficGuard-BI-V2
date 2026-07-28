import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../domain/providers/dashboard_provider.dart';
import '../../data/models/dashboard_model.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/widgets/kpi_card.dart';
import '../../../../shared/widgets/loading_widget.dart';
import '../../../../shared/widgets/app_scaffold.dart';
import '../../../../features/auth/domain/providers/auth_provider.dart';
// import 'superset_dashboard.dart'; // <-- DÉSACTIVÉ : la vue Superset (même dossier)

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MainScaffold(
      currentIndex: 0,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Tableau de bord'),
              Consumer(builder: (_, ref, __) {
                final user = ref.watch(currentUserProvider);
                return Text(
                  'Bonjour, Mourad KADRAOUI',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w400),
                );
              }),
            ],
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh_rounded),
              onPressed: () {
                ref.invalidate(dashboardStatsProvider);
                ref.invalidate(recentActivitiesProvider);
              },
            ),
            IconButton(
              icon: const Icon(Icons.notifications_outlined),
              onPressed: () => context.go('/alerts'),
            ),
            IconButton(
              icon: const Icon(Icons.account_circle_outlined),
              tooltip: 'Profil',
              onPressed: () => context.go('/profile'),
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(dashboardStatsProvider);
            ref.invalidate(recentActivitiesProvider);
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _KpiGrid(),
                const SizedBox(height: 24),
                _QuickActions(),
                const SizedBox(height: 24),
                // _SupersetSection(), // <-- DÉSACTIVÉ : le dashboard Superset embarqué
                _RecentActivities(),
                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// DÉSACTIVÉ : section affichant le dashboard Superset embarqué (erreur 403).
// Hauteur fixe obligatoire (600 px) car on est dans un SingleChildScrollView.
// =============================================================================
// class _SupersetSection extends StatelessWidget {
//   @override
//   Widget build(BuildContext context) {
//     final isDark = Theme.of(context).brightness == Brightness.dark;
//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         Text('Analyse avancée',
//             style: Theme.of(context).textTheme.titleLarge),
//         const SizedBox(height: 12),
//         ClipRRect(
//           borderRadius: BorderRadius.circular(12),
//           child: Container(
//             height: 600, // ajustez selon la taille de votre dashboard
//             decoration: BoxDecoration(
//               border: Border.all(
//                 color: isDark ? AppColors.dividerDark : AppColors.dividerLight,
//               ),
//               borderRadius: BorderRadius.circular(12),
//             ),
//             child: const SupersetDashboardView(),
//           ),
//         ),
//       ],
//     );
//   }
// }

class _KpiGrid extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(dashboardStatsProvider);
    return statsAsync.when(
      loading: () => GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 1.4,
        children: List.generate(4, (_) => const ShimmerCard(height: 120)),
      ),
      error: (e, _) => const SizedBox.shrink(),
      data: (stats) => GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 1.4,
        children: [
          KpiCard(
            title: 'Infractions',
            value: stats.totalInfractions.toString(),
            subtitle: '+${stats.todayInfractions} aujourd\'hui',
            icon: Icons.gavel_rounded,
            gradient: const [Color(0xFF1D4ED8), Color(0xFF3B82F6)],
            trend: stats.infractionsTrend != null
                ? '${stats.infractionsTrend!.toStringAsFixed(1)}%'
                : null,
            trendUp: (stats.infractionsTrend ?? 0) > 0,
          ),
          KpiCard(
            title: 'Véhicules',
            value: stats.totalVehicles.toString(),
            subtitle: '${stats.activeVehicles} actifs',
            icon: Icons.directions_car_rounded,
            gradient: const [Color(0xFF059669), Color(0xFF10B981)],
          ),
          KpiCard(
            title: 'Alertes',
            value: stats.totalAlerts.toString(),
            subtitle: '${stats.pendingAlerts} en attente',
            icon: Icons.notifications_active_rounded,
            gradient: const [Color(0xFFD97706), Color(0xFFF59E0B)],
            trend: stats.alertsTrend != null
                ? '${stats.alertsTrend!.toStringAsFixed(1)}%'
                : null,
            trendUp: (stats.alertsTrend ?? 0) < 0,
          ),
          KpiCard(
            title: 'Points noirs',
            value: stats.totalBlackSpots.toString(),
            subtitle: 'Zones à risque',
            icon: Icons.location_on_rounded,
            gradient: const [Color(0xFFDC2626), Color(0xFFEF4444)],
          ),
        ],
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final actions = [
      (Icons.upload_file_rounded, 'Upload vidéo', AppColors.primary,
          '/upload-video'),
      (Icons.location_on_rounded, 'Nouveau point noir', AppColors.danger,
          '/black-spots/create'),
      (Icons.gavel_rounded, 'Infractions', AppColors.warning, '/infractions'),
      (Icons.analytics_rounded, 'Statistiques', AppColors.success,
          '/dashboard'),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Actions rapides',
            style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 4,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          children: actions
              .map(
                (a) => InkWell(
                  onTap: () => context.go(a.$4),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    decoration: BoxDecoration(
                      color: a.$3.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                      border:
                          Border.all(color: a.$3.withValues(alpha: 0.3)),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(a.$1, color: a.$3, size: 26),
                        const SizedBox(height: 6),
                        Text(
                          a.$2,
                          style: TextStyle(
                            color: a.$3,
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            fontFamily: 'Cairo',
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
              )
              .toList(),
        ),
      ],
    );
  }
}

class _RecentActivities extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activitiesAsync = ref.watch(recentActivitiesProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Activités récentes',
                style: Theme.of(context).textTheme.titleLarge),
            TextButton(
              onPressed: () {},
              child: const Text('Voir tout'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        activitiesAsync.when(
          loading: () => Column(
            children: List.generate(
                4, (_) => const Padding(
                      padding: EdgeInsets.only(bottom: 8),
                      child: ShimmerCard(height: 72),
                    )),
          ),
          error: (e, _) => const SizedBox.shrink(),
          data: (activities) {
            if (activities.isEmpty) {
              return Container(
                padding: const EdgeInsets.all(24),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isDark ? AppColors.cardDark : AppColors.cardLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text('Aucune activité récente'),
              );
            }
            return ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: activities.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (_, i) => _ActivityTile(activity: activities[i]),
            );
          },
        ),
      ],
    );
  }
}

class _ActivityTile extends StatelessWidget {
  final RecentActivity activity;
  const _ActivityTile({required this.activity});

  IconData get _icon {
    return switch (activity.type) {
      'infraction' => Icons.gavel_rounded,
      'alert' => Icons.notifications_active_rounded,
      'vehicle' => Icons.directions_car_rounded,
      'black_spot' => Icons.location_on_rounded,
      'video' => Icons.videocam_rounded,
      _ => Icons.info_rounded,
    };
  }

  Color get _color {
    return switch (activity.severity?.toLowerCase()) {
      'high' || 'critical' => AppColors.danger,
      'medium' => AppColors.warning,
      'low' => AppColors.info,
      _ => AppColors.primary,
    };
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : AppColors.cardLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark ? AppColors.dividerDark : AppColors.dividerLight,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: _color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(_icon, color: _color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(activity.title,
                    style: Theme.of(context).textTheme.titleMedium,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
                const SizedBox(height: 2),
                Text(activity.description,
                    style: Theme.of(context).textTheme.bodySmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            DateFormatter.formatRelative(activity.createdAt),
            style: Theme.of(context).textTheme.labelSmall,
          ),
        ],
      ),
    );
  }
}