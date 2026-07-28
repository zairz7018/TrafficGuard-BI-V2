import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../domain/providers/video_provider.dart';
import '../../data/models/video_model.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/widgets/loading_widget.dart';
import '../../../../shared/widgets/error_display_widget.dart';
import '../../../../shared/widgets/empty_state_widget.dart';
import '../../../../shared/widgets/status_badge.dart';

class DetectionResultsScreen extends ConsumerWidget {
  final String videoId;
  const DetectionResultsScreen({super.key, required this.videoId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final resultsAsync = ref.watch(videoResultsProvider(videoId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Résultats de détection'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => context.go('/upload-video'),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => ref.invalidate(videoResultsProvider(videoId)),
          ),
        ],
      ),
      body: resultsAsync.when(
        loading: () =>
            const FullScreenLoading(message: 'Chargement des résultats...'),
        error: (e, _) => ErrorDisplayWidget(
          message: e.toString(),
          onRetry: () => ref.invalidate(videoResultsProvider(videoId)),
        ),
        data: (data) => _ResultsView(data: data),
      ),
    );
  }
}

class _ResultsView extends StatelessWidget {
  final VideoResultsResponse data;
  const _ResultsView({required this.data});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final video = data.video;
    final results = data.results;

    return Column(
      children: [
        // Summary banner
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          color: isDark ? AppColors.cardDark : AppColors.bgLight,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.analytics_rounded,
                      color: AppColors.primary, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(video.filename,
                        style: Theme.of(context).textTheme.titleMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                  ),
                  StatusBadge.fromStatus(video.status),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  _SummaryChip(
                    label: 'Détections',
                    value: results.length.toString(),
                    color: AppColors.primary,
                    icon: Icons.search_rounded,
                  ),
                  const SizedBox(width: 10),
                  if (video.processedAt != null)
                    _SummaryChip(
                      label: 'Traité le',
                      value: DateFormatter.formatDate(video.processedAt!),
                      color: AppColors.success,
                      icon: Icons.check_circle_rounded,
                    ),
                ],
              ),
            ],
          ),
        ),

        // Results list
        Expanded(
          child: results.isEmpty
              ? video.status == 'processing'
                  ? const Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircularProgressIndicator(color: AppColors.primary),
                          SizedBox(height: 16),
                          Text('Analyse en cours...',
                              style: TextStyle(fontFamily: 'Cairo')),
                        ],
                      ),
                    )
                  : const EmptyStateWidget(
                      icon: Icons.check_circle_outline_rounded,
                      title: 'Aucune infraction détectée',
                      subtitle: 'L\'IA n\'a trouvé aucune anomalie.',
                    )
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: results.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (_, i) =>
                      _DetectionCard(result: results[i], isDark: isDark),
                ),
        ),
      ],
    );
  }
}

class _SummaryChip extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final IconData icon;
  const _SummaryChip(
      {required this.label,
      required this.value,
      required this.color,
      required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
          Text('$value $label',
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                fontFamily: 'Cairo',
              )),
        ],
      ),
    );
  }
}

class _DetectionCard extends StatelessWidget {
  final DetectionResult result;
  final bool isDark;
  const _DetectionCard({required this.result, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final confidence = (result.confidence * 100).toStringAsFixed(0);
    final Color confidenceColor = result.confidence > 0.8
        ? AppColors.danger
        : result.confidence > 0.6
            ? AppColors.warning
            : AppColors.info;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : AppColors.cardLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color: isDark ? AppColors.dividerDark : AppColors.dividerLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (result.frameUrl != null)
            ClipRRect(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(12)),
              child: CachedNetworkImage(
                imageUrl: result.frameUrl!,
                height: 180,
                width: double.infinity,
                fit: BoxFit.cover,
                placeholder: (_, __) => const ShimmerCard(height: 180),
                errorWidget: (_, __, ___) => Container(
                  height: 180,
                  color: isDark ? AppColors.cardDark2 : AppColors.bgLight,
                  child: const Center(
                    child: Icon(Icons.image_not_supported_outlined,
                        color: AppColors.textMutedDark, size: 36),
                  ),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(result.type,
                          style: Theme.of(context).textTheme.titleMedium),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: confidenceColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'Confiance $confidence%',
                        style: TextStyle(
                          color: confidenceColor,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          fontFamily: 'Cairo',
                        ),
                      ),
                    ),
                  ],
                ),
                if (result.vehiclePlate != null) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.directions_car_rounded,
                          size: 14, color: AppColors.textMutedDark),
                      const SizedBox(width: 6),
                      Text(result.vehiclePlate!,
                          style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                ],
                if (result.description != null) ...[
                  const SizedBox(height: 6),
                  Text(result.description!,
                      style: Theme.of(context).textTheme.bodySmall),
                ],
                const SizedBox(height: 6),
                Text(
                  'T+${result.timestamp.toStringAsFixed(2)}s',
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
