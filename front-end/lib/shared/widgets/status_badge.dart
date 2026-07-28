import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';

enum BadgeStyle { success, warning, danger, info, neutral }

class StatusBadge extends StatelessWidget {
  final String label;
  final BadgeStyle style;
  final bool small;

  const StatusBadge({
    super.key,
    required this.label,
    this.style = BadgeStyle.neutral,
    this.small = false,
  });

  factory StatusBadge.fromStatus(String status) {
    final s = status.toLowerCase();
    BadgeStyle style;
    if (['active', 'resolved', 'valid', 'compliant'].contains(s)) {
      style = BadgeStyle.success;
    } else if (['pending', 'warning', 'medium'].contains(s)) {
      style = BadgeStyle.warning;
    } else if (['danger', 'critical', 'high', 'stolen', 'suspended', 'urgent'].contains(s)) {
      style = BadgeStyle.danger;
    } else if (['info', 'acknowledged', 'low'].contains(s)) {
      style = BadgeStyle.info;
    } else {
      style = BadgeStyle.neutral;
    }
    return StatusBadge(label: status, style: style);
  }

  Color get _bg {
    return switch (style) {
      BadgeStyle.success => AppColors.successLight,
      BadgeStyle.warning => AppColors.warningLight,
      BadgeStyle.danger => AppColors.dangerLight,
      BadgeStyle.info => AppColors.infoLight,
      BadgeStyle.neutral => const Color(0xFF334155),
    };
  }

  Color get _fg {
    return switch (style) {
      BadgeStyle.success => AppColors.success,
      BadgeStyle.warning => AppColors.warning,
      BadgeStyle.danger => AppColors.danger,
      BadgeStyle.info => AppColors.info,
      BadgeStyle.neutral => AppColors.textSecondaryDark,
    };
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: small ? 8 : 10,
        vertical: small ? 2 : 4,
      ),
      decoration: BoxDecoration(
        color: _bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: _fg,
          fontSize: small ? 10 : 12,
          fontWeight: FontWeight.w600,
          fontFamily: 'Cairo',
        ),
      ),
    );
  }
}

class SeverityBadge extends StatusBadge {
  SeverityBadge.high({super.key})
      : super(label: 'Élevé', style: BadgeStyle.danger);
  SeverityBadge.medium({super.key})
      : super(label: 'Moyen', style: BadgeStyle.warning);
  SeverityBadge.low({super.key})
      : super(label: 'Faible', style: BadgeStyle.info);
  SeverityBadge.critical({super.key})
      : super(label: 'Critique', style: BadgeStyle.danger);
}
