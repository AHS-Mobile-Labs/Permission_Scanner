import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_scanner/models/app_info.dart';
import 'package:permission_scanner/services/app_providers.dart';
import 'package:permission_scanner/utils/app_colors.dart';
import 'package:permission_scanner/widgets/risk_badge.dart';

class AppCompareScreen extends ConsumerStatefulWidget {
  const AppCompareScreen({super.key});

  @override
  ConsumerState<AppCompareScreen> createState() => _AppCompareScreenState();
}

class _AppCompareScreenState extends ConsumerState<AppCompareScreen> {
  String? _leftPackage;
  String? _rightPackage;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final appsAsync = ref.watch(installedAppsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Compare Apps')),
      body: appsAsync.when(
        skipLoadingOnReload: true,
        data: (apps) {
          final sorted = List<AppInfo>.from(apps)
            ..sort((a, b) => a.appName.compareTo(b.appName));
          if (sorted.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.compare_arrows_rounded,
                      size: 48,
                      color: colors.textLight,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'No apps available to compare',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: colors.textDark,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Scan apps from the dashboard first to compare permissions side-by-side.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        color: colors.textLight,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }
          final validPackages = sorted.map((a) => a.packageName).toSet();
          if (_leftPackage == null || !validPackages.contains(_leftPackage)) {
            _leftPackage = sorted.first.packageName;
          }
          if (_rightPackage == null || !validPackages.contains(_rightPackage)) {
            _rightPackage = sorted.length > 1
                ? sorted[1].packageName
                : sorted.first.packageName;
          }
          final left = sorted.firstWhere(
            (app) => app.packageName == _leftPackage,
            orElse: () => sorted.first,
          );
          final right = sorted.firstWhere(
            (app) => app.packageName == _rightPackage,
            orElse: () => sorted.first,
          );

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
            children: [
              Row(
                children: [
                  Expanded(
                    child: _appPicker(
                      colors,
                      sorted,
                      _leftPackage,
                      (value) => setState(() => _leftPackage = value),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _appPicker(
                      colors,
                      sorted,
                      _rightPackage,
                      (value) => setState(() => _rightPackage = value),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: _summaryCard(colors, left)),
                  const SizedBox(width: 10),
                  Expanded(child: _summaryCard(colors, right)),
                ],
              ),
              const SizedBox(height: 16),
              _comparisonTable(colors, left, right),
            ],
          );
        },
        loading: () => Center(
          child: CircularProgressIndicator(color: colors.primary),
        ),
        error: (error, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.error_outline_rounded,
                  size: 48,
                  color: colors.riskDangerous,
                ),
                const SizedBox(height: 12),
                Text(
                  'Unable to load apps: $error',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: colors.textDark,
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () =>
                      ref.read(installedAppsProvider.notifier).forceRefresh(),
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _appPicker(
    AppPalette colors,
    List<AppInfo> apps,
    String? value,
    ValueChanged<String?> onChanged,
  ) {
    return Container(
      height: 46,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: colors.surfaceVariant,
        borderRadius: BorderRadius.circular(12),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          isExpanded: true,
          value: value,
          dropdownColor: colors.cardBackground,
          icon: const Icon(Icons.keyboard_arrow_down_rounded),
          items: apps
              .map(
                (app) => DropdownMenuItem(
                  value: app.packageName,
                  child: Text(
                    app.appName,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: colors.textDark,
                    ),
                  ),
                ),
              )
              .toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }

  Widget _summaryCard(AppPalette colors, AppInfo app) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            app.appName,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: colors.textDark,
              fontWeight: FontWeight.w800,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: RiskBadge(riskLevel: app.riskLevel),
          ),
          const SizedBox(height: 14),
          Text(
            '${app.privacyScore}/100',
            style: TextStyle(
              color: _scoreColor(colors, app.privacyScore),
              fontSize: 28,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Privacy score',
            style: TextStyle(
              color: colors.textLight,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _comparisonTable(AppPalette colors, AppInfo left, AppInfo right) {
    final rows = [
      _MetricRow(
        'Permission count',
        left.permissions.length.toString(),
        right.permissions.length.toString(),
      ),
      _MetricRow(
        'Dangerous permissions',
        left.dangerousPermissionCount.toString(),
        right.dangerousPermissionCount.toString(),
      ),
      _MetricRow(
        'Tracker SDK count',
        left.trackers.length.toString(),
        right.trackers.length.toString(),
      ),
      _MetricRow(
        'Background services',
        left.serviceCount.toString(),
        right.serviceCount.toString(),
      ),
      _MetricRow(
        'Auto-start behavior',
        left.runsAtBoot ? 'Yes' : 'No',
        right.runsAtBoot ? 'Yes' : 'No',
      ),
      _MetricRow(
        'Internet data risk',
        _internetRisk(left),
        _internetRisk(right),
      ),
      _MetricRow(
        'Open source status',
        _openSourceStatus(left),
        _openSourceStatus(right),
      ),
    ];

    return Container(
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.divider),
      ),
      child: Column(children: rows.map((row) => _tableRow(colors, row)).toList()),
    );
  }

  Widget _tableRow(AppPalette colors, _MetricRow row) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.divider)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              row.label,
              style: TextStyle(
                color: colors.textLight,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Expanded(child: _valueText(colors, row.left)),
          Expanded(child: _valueText(colors, row.right)),
        ],
      ),
    );
  }

  Widget _valueText(AppPalette colors, String value) {
    return Text(
      value,
      textAlign: TextAlign.center,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        color: colors.textDark,
        fontSize: 12,
        fontWeight: FontWeight.w800,
      ),
    );
  }

  String _internetRisk(AppInfo app) {
    if (!app.hasInternetAccess) return 'Offline';
    if (app.contactsInternetCombo || app.smsCallInternetCombo) return 'High';
    if (app.trackers.isNotEmpty) return 'Medium';
    return 'Low';
  }

  String _openSourceStatus(AppInfo app) {
    final package = app.packageName.toLowerCase();
    if (package.contains('signal') ||
        package.contains('fdroid') ||
        package.contains('mozilla')) {
      return 'Likely open';
    }
    return app.installSource == 'Unknown' ? 'Unknown' : 'Not verified';
  }

  Color _scoreColor(AppPalette colors, int score) {
    if (score >= 85) return colors.riskSafe;
    if (score >= 65) return colors.riskMedium;
    if (score >= 40) return colors.riskDangerous;
    return colors.riskCritical;
  }
}

class _MetricRow {
  final String label;
  final String left;
  final String right;

  const _MetricRow(this.label, this.left, this.right);
}
