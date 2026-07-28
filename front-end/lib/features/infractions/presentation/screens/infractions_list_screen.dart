import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../domain/providers/infractions_provider.dart';
import '../../data/models/infraction_model.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/widgets/loading_widget.dart';
import '../../../../shared/widgets/error_display_widget.dart';
import '../../../../shared/widgets/empty_state_widget.dart';
import '../../../../shared/widgets/status_badge.dart';
import '../../../../shared/widgets/app_scaffold.dart';

class InfractionsListScreen extends ConsumerStatefulWidget {
  const InfractionsListScreen({super.key});

  @override
  ConsumerState<InfractionsListScreen> createState() =>
      _InfractionsListScreenState();
}

class _InfractionsListScreenState
    extends ConsumerState<InfractionsListScreen> {
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final infractionsAsync = ref.watch(infractionsListProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return MainScaffold(
      currentIndex: 1,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Infractions'),
          actions: [
            IconButton(
              icon: const Icon(Icons.filter_list_rounded),
              onPressed: _showFilters,
            ),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(60),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: TextField(
                controller: _searchCtrl,
                decoration: InputDecoration(
                  hintText: 'Rechercher par plaque, type...',
                  prefixIcon: const Icon(Icons.search_rounded, size: 20),
                  suffixIcon: _searchCtrl.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, size: 18),
                          onPressed: () {
                            _searchCtrl.clear();
                            ref
                                .read(infractionSearchProvider.notifier)
                                .state = '';
                          },
                        )
                      : null,
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 10),
                  isDense: true,
                ),
                onChanged: (v) =>
                    ref.read(infractionSearchProvider.notifier).state = v,
              ),
            ),
          ),
        ),
        body: infractionsAsync.when(
          loading: () => const ShimmerList(),
          error: (e, _) => ErrorDisplayWidget(
            message: e.toString(),
            onRetry: () => ref.invalidate(infractionsListProvider),
          ),
          data: (page) {
            if (page.items.isEmpty) {
              return const EmptyStateWidget(
                icon: Icons.gavel_rounded,
                title: 'Aucune infraction trouvée',
                subtitle:
                    'Les infractions détectées apparaîtront ici.',
              );
            }
            return Column(
              children: [
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    children: [
                      Text(
                        '${page.total} infractions',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    itemCount: page.items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (_, i) =>
                        _InfractionCard(infraction: page.items[i]),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  void _showFilters() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => const _FilterSheet(),
    );
  }
}

class _InfractionCard extends StatelessWidget {
  final InfractionModel infraction;
  const _InfractionCard({required this.infraction});

  Color get _severityColor {
    return switch (infraction.severity.toLowerCase()) {
      'critical' => AppColors.danger,
      'high' => AppColors.danger,
      'medium' => AppColors.warning,
      'low' => AppColors.info,
      _ => AppColors.primary,
    };
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      onTap: () => context.go('/infractions/${infraction.id}'),
      borderRadius: BorderRadius.circular(12),
      child: Container(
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
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: _severityColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(Icons.gavel_rounded,
                  color: _severityColor, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        infraction.vehiclePlate,
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(width: 8),
                      StatusBadge.fromStatus(infraction.severity),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    infraction.type,
                    style: Theme.of(context).textTheme.bodySmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (infraction.location != null) ...[
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        const Icon(Icons.location_on_outlined,
                            size: 12, color: AppColors.textMutedDark),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            infraction.location!,
                            style: Theme.of(context).textTheme.labelSmall,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                StatusBadge.fromStatus(infraction.status),
                const SizedBox(height: 6),
                Text(
                  DateFormatter.formatDate(infraction.detectedAt),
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

class _FilterSheet extends ConsumerWidget {
  const _FilterSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final severity = ref.watch(infractionSeverityFilterProvider);
    final status = ref.watch(infractionStatusFilterProvider);

    return Padding(
      padding: EdgeInsets.fromLTRB(
          16, 16, 16, MediaQuery.of(context).viewInsets.bottom + 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.dividerDark,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text('Filtres', style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 16),
          Text('Gravité', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: ['low', 'medium', 'high', 'critical'].map((s) {
              final selected = severity == s;
              return FilterChip(
                label: Text(s.toUpperCase()),
                selected: selected,
                onSelected: (_) => ref
                    .read(infractionSeverityFilterProvider.notifier)
                    .state = selected ? null : s,
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          Text('Statut', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: ['pending', 'processed', 'cancelled'].map((s) {
              final selected = status == s;
              return FilterChip(
                label: Text(s),
                selected: selected,
                onSelected: (_) => ref
                    .read(infractionStatusFilterProvider.notifier)
                    .state = selected ? null : s,
              );
            }).toList(),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    ref.read(infractionSeverityFilterProvider.notifier).state =
                        null;
                    ref.read(infractionStatusFilterProvider.notifier).state =
                        null;
                    Navigator.pop(context);
                  },
                  child: const Text('Réinitialiser'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Appliquer'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
