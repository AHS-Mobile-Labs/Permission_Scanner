import 'dart:io';
import 'package:flutter/material.dart';
import 'package:permission_scanner/models/app_info.dart';
import 'package:permission_scanner/utils/app_colors.dart';
import 'package:permission_scanner/widgets/risk_badge.dart';

class AppCard extends StatelessWidget {
  final AppInfo app;
  final VoidCallback onTap;

  const AppCard({super.key, required this.app, required this.onTap});

  Color _barColorForRisk(RiskLevel level, AppPalette colors) {
    switch (level) {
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

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final riskRatio = (100 - app.privacyScore) / 100;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Material(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: colors.divider),
            ),
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                // App Icon
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: 48,
                    height: 48,
                    color: colors.surfaceVariant,
                    child:
                        app.iconPath != null &&
                            app.iconPath!.isNotEmpty &&
                            app.iconPath!.startsWith('/')
                        ? Image.file(
                            File(app.iconPath!),
                            width: 48,
                            height: 48,
                            fit: BoxFit.cover,
                            filterQuality: FilterQuality.medium,
                            cacheWidth: 96,
                            errorBuilder: (_, _, _) => Icon(
                              Icons.apps_rounded,
                              size: 26,
                              color: colors.primary,
                            ),
                          )
                        : Icon(
                            Icons.apps_rounded,
                            size: 26,
                            color: colors.primary,
                          ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              app.appName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: colors.textDark,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          RiskBadge(riskLevel: app.riskLevel, compact: true),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        app.packageName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: colors.textLight,
                          fontSize: 11,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(3),
                              child: LinearProgressIndicator(
                                value: riskRatio,
                                minHeight: 4,
                                backgroundColor: colors.divider,
                                valueColor: AlwaysStoppedAnimation(
                                  _barColorForRisk(app.riskLevel, colors),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            '${app.privacyScore}/100',
                            style: TextStyle(
                              color: colors.textLight,
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                      if (app.trackers.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Icon(
                              Icons.radar_rounded,
                              size: 13,
                              color: colors.secondary,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${app.trackers.length} tracker SDKs',
                              style: TextStyle(
                                color: colors.textLight,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  Icons.chevron_right_rounded,
                  color: colors.textLight,
                  size: 18,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
