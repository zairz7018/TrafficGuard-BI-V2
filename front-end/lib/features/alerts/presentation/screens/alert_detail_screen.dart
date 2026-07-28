import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../domain/providers/alerts_provider.dart';
import '../../data/models/alert_model.dart';
import '../../data/services/alerts_api_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/widgets/loading_widget.dart';
import '../../../../shared/widgets/error_display_widget.dart';
import '../../../../shared/widgets/status_badge.dart';
import '../../../../shared/widgets/app_button.dart';

class AlertDetailScreen extends ConsumerWidget {
  final String id;
  const AlertDetailScreen({super.key, required this.id});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alertAsync = ref.watch(alertDetailProvider(id));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Détail alerte'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => context.pop(),
        ),
      ),
      body: alertAsync.when(
        loading: () => const FullScreenLoading(),
        error: (e, _) => ErrorDisplayWidget(
          message: e.toString(),
          onRetry: () => ref.invalidate(alertDetailProvider(id)),
        ),
        data: (alert) => _AlertDetailView(alert: alert, alertId: id),
      ),
    );
  }
}

class _AlertDetailView extends ConsumerStatefulWidget {
  final AlertModel alert;
  final String alertId;
  const _AlertDetailView({required this.alert, required this.alertId});

  @override
  ConsumerState<_AlertDetailView> createState() => _AlertDetailViewState();
}

class _AlertDetailViewState extends ConsumerState<_AlertDetailView> {
  bool _isAcknowledging = false;

  Color get _severityColor {
    return switch (widget.alert.severity.toLowerCase()) {
      'critical' || 'high' => AppColors.danger,
      'medium' => AppColors.warning,
      _ => AppColors.info,
    };
  }

  Future<void> _acknowledge() async {
    setState(() => _isAcknowledging = true);
    try {
      await ref.read(alertsApiServiceProvider).acknowledgeAlert(widget.alertId);
      ref.invalidate(alertDetailProvider(widget.alertId));
      ref.invalidate(alertsListProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Alerte prise en compte.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(e.toString()),
              backgroundColor: AppColors.danger),
        );
      }
    } finally {
      if (mounted) setState(() => _isAcknowledging = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final alert = widget.alert;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Alert header
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  _severityColor.withValues(alpha: 0.15),
                  _severityColor.withValues(alpha: 0.05)
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              border:
                  Border.all(color: _severityColor.withValues(alpha: 0.3)),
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
                      child: Icon(Icons.notifications_active_rounded,
                          color: _severityColor, size: 28),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(alert.title,
                              style:
                                  Theme.of(context).textTheme.headlineSmall),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 8,
                            children: [
                              StatusBadge.fromStatus(alert.severity),
                              StatusBadge.fromStatus(alert.status),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(alert.message,
                    style: Theme.of(context).textTheme.bodyLarge),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Info
          Text('Informations', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              color: isDark ? AppColors.cardDark : AppColors.cardLight,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                  color: isDark ? AppColors.dividerDark : AppColors.dividerLight),
            ),
            child: Column(
              children: [
                _Row('Type', alert.type),
                const Divider(height: 1),
                _Row('Date', DateFormatter.formatDateTime(alert.createdAt)),
                if (alert.vehiclePlate != null) ...[
                  const Divider(height: 1),
                  _Row('Véhicule', alert.vehiclePlate!),
                ],
                if (alert.location != null) ...[
                  const Divider(height: 1),
                  _Row('Localisation', alert.location!),
                ],
                if (alert.acknowledgedAt != null) ...[
                  const Divider(height: 1),
                  _Row('Vu le',
                      DateFormatter.formatDateTime(alert.acknowledgedAt!)),
                ],
                if (alert.resolvedAt != null) ...[
                  const Divider(height: 1),
                  _Row('Résolu le',
                      DateFormatter.formatDateTime(alert.resolvedAt!)),
                ],
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Action
          if (alert.status == 'pending')
            AppButton(
              label: 'Prendre en compte',
              onPressed: _acknowledge,
              isLoading: _isAcknowledging,
              icon: Icons.check_circle_rounded,
            ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final String label;
  final String value;
  const _Row(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodySmall),
          Flexible(
            child: Text(value,
                style: Theme.of(context).textTheme.titleSmall,
                textAlign: TextAlign.right),
          ),
        ],
      ),
    );
  }
}
