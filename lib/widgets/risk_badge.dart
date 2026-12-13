import 'package:flutter/material.dart';
import 'package:permission_scanner/models/app_info.dart';
import 'package:permission_scanner/utils/app_colors.dart';

class RiskBadge extends StatelessWidget {
  final RiskLevel riskLevel;
  final bool compact;

  const RiskBadge({super.key, required this.riskLevel, this.compact = false});

  Color _color(AppPalette colors) {
    switch (riskLevel) {
      case RiskLevel.safe:
        return colors.riskSafe;
      case RiskLevel.medium:
        return colors.riskMedium;
      case RiskLevel.high:
        return colors.riskDangerous;
      case RiskLevel.critical:
        return colors.riskCritical;
    }
  }

  Color _bgColor(AppPalette colors) {
    switch (riskLevel) {
      case RiskLevel.safe:
        return colors.riskSafeContainer;
      case RiskLevel.medium:
        return colors.riskMediumContainer;
      case RiskLevel.high:
        return colors.riskDangerousContainer;
      case RiskLevel.critical:
        return colors.riskCriticalContainer;
    }
  }

  String get _label {
    switch (riskLevel) {
      case RiskLevel.safe:
        return 'Safe';
      case RiskLevel.medium:
        return 'Medium Risk';
      case RiskLevel.high:
        return 'High Risk';
      case RiskLevel.critical:
        return 'Critical';
    }
  }

  IconData get _icon {
    switch (riskLevel) {
      case RiskLevel.safe:
        return Icons.check_circle_rounded;
      case RiskLevel.medium:
        return Icons.warning_amber_rounded;
      case RiskLevel.high:
        return Icons.error_rounded;
      case RiskLevel.critical:
        return Icons.gpp_bad_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final color = _color(colors);
    final bgColor = _bgColor(colors);

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 6 : 8,
        vertical: compact ? 3 : 4,
      ),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(_icon, size: compact ? 10 : 12, color: color),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              _label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: compact ? 10 : 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
