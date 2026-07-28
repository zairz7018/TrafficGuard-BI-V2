import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../domain/providers/infractions_provider.dart';
import '../../data/models/infraction_model.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/widgets/loading_widget.dart';
import '../../../../shared/widgets/error_display_widget.dart';
import '../../../../shared/widgets/status_badge.dart';

class InfractionDetailScreen extends ConsumerWidget {
  final String id;
  const InfractionDetailScreen({super.key, required this.id});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final infractionAsync = ref.watch(infractionDetailProvider(id));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Détail infraction'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => context.pop(),
        ),
      ),
      body: infractionAsync.when(
        loading: () => const FullScreenLoading(message: 'Chargement...'),
        error: (e, _) => ErrorDisplayWidget(
          message: e.toString(),
          onRetry: () => ref.invalidate(infractionDetailProvider(id)),
        ),
        data: (infraction) => _InfractionDetailView(
          infraction: infraction,
          infractionId: id,
        ),
      ),
    );
  }
}

class _InfractionDetailView extends ConsumerWidget {
  final InfractionModel infraction;
  final String infractionId;
  const _InfractionDetailView({
    required this.infraction,
    required this.infractionId,
  });

  Color get _severityColor {
    return switch (infraction.severity.toLowerCase()) {
      'critical' || 'high' => AppColors.danger,
      'medium' => AppColors.warning,
      _ => AppColors.info,
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final statusState = ref.watch(infractionStatusProvider);
    final isPending = infraction.status.toUpperCase() == 'PENDING';
    final isLoading = statusState is AsyncLoading;

    Future<void> changeStatus(String newStatus) async {
      final updated = await ref
          .read(infractionStatusProvider.notifier)
          .updateStatus(infractionId, newStatus);
      if (updated != null && context.mounted) {
        ref.invalidate(infractionDetailProvider(infractionId));
        ref.invalidate(infractionsListProvider);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(newStatus == 'CONFIRMED'
                ? 'Infraction confirmée'
                : 'Infraction rejetée'),
            backgroundColor: newStatus == 'CONFIRMED'
                ? AppColors.success
                : AppColors.danger,
          ),
        );
      }
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [_severityColor.withValues(alpha: 0.15), _severityColor.withValues(alpha: 0.05)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _severityColor.withValues(alpha: 0.3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: _severityColor.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(Icons.gavel_rounded,
                          color: _severityColor, size: 28),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            infraction.vehiclePlate,
                            style: Theme.of(context)
                                .textTheme
                                .headlineSmall
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 4),
                          StatusBadge.fromStatus(infraction.severity),
                        ],
                      ),
                    ),
                    StatusBadge.fromStatus(infraction.status),
                  ],
                ),
                const SizedBox(height: 16),
                Text(infraction.type,
                    style: Theme.of(context).textTheme.bodyLarge),
                if (infraction.description != null) ...[
                  const SizedBox(height: 8),
                  Text(infraction.description!,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: AppColors.textSecondaryDark,
                          )),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Evidence image
          if (infraction.imageUrl != null) ...[
            Text('Capture', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: CachedNetworkImage(
                imageUrl: infraction.imageUrl!,
                width: double.infinity,
                height: 200,
                fit: BoxFit.cover,
                placeholder: (_, __) => const ShimmerCard(height: 200),
                errorWidget: (_, __, ___) => Container(
                  height: 200,
                  color: isDark ? AppColors.cardDark2 : AppColors.bgLight,
                  child: const Center(
                    child: Icon(Icons.image_not_supported_outlined,
                        size: 48, color: AppColors.textMutedDark),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],

          // Details
          Text('Informations', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          _DetailCard(
            isDark: isDark,
            children: [
              _DetailRow(
                  icon: Icons.calendar_today_rounded,
                  label: 'Date de détection',
                  value: DateFormatter.formatDateTime(infraction.detectedAt)),
              const Divider(height: 1),
              if (infraction.location != null)
                _DetailRow(
                    icon: Icons.location_on_rounded,
                    label: 'Localisation',
                    value: infraction.location!),
              if (infraction.fineAmount != null) ...[
                const Divider(height: 1),
                _DetailRow(
                    icon: Icons.payments_rounded,
                    label: 'Amende',
                    value: '${infraction.fineAmount!.toStringAsFixed(0)} MAD'),
              ],
              if (infraction.agentName != null) ...[
                const Divider(height: 1),
                _DetailRow(
                    icon: Icons.person_rounded,
                    label: 'Agent',
                    value: infraction.agentName!),
              ],
              if (infraction.processedAt != null) ...[
                const Divider(height: 1),
                _DetailRow(
                    icon: Icons.check_circle_rounded,
                    label: 'Traité le',
                    value: DateFormatter.formatDateTime(
                        infraction.processedAt!)),
              ],
            ],
          ),
          // Action buttons — only for PENDING infractions
          if (isPending) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: AppButton(
                    label: 'Confirmer',
                    icon: Icons.check_circle_rounded,
                    isLoading: isLoading,
                    onPressed: isLoading ? null : () => changeStatus('CONFIRMED'),
                    variant: AppButtonVariant.secondary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: AppButton(
                    label: 'Rejeter',
                    icon: Icons.cancel_rounded,
                    isLoading: isLoading,
                    onPressed: isLoading ? null : () => changeStatus('DISMISSED'),
                    variant: AppButtonVariant.danger,
                  ),
                ),
              ],
            ),
          ] else ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                color: infraction.status.toUpperCase() == 'CONFIRMED'
                    ? AppColors.successLight
                    : AppColors.dangerLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    infraction.status.toUpperCase() == 'CONFIRMED'
                        ? Icons.check_circle_rounded
                        : Icons.cancel_rounded,
                    color: infraction.status.toUpperCase() == 'CONFIRMED'
                        ? AppColors.success
                        : AppColors.danger,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    infraction.status.toUpperCase() == 'CONFIRMED'
                        ? 'Infraction confirmée'
                        : 'Infraction rejetée',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontFamily: 'Cairo',
                      color: infraction.status.toUpperCase() == 'CONFIRMED'
                          ? AppColors.success
                          : AppColors.danger,
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}

class _DetailCard extends StatelessWidget {
  final bool isDark;
  final List<Widget> children;
  const _DetailCard({required this.isDark, required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : AppColors.cardLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color: isDark ? AppColors.dividerDark : AppColors.dividerLight),
      ),
      child: Column(children: children),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _DetailRow(
      {required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: Theme.of(context).textTheme.labelSmall),
                const SizedBox(height: 2),
                Text(value, style: Theme.of(context).textTheme.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
