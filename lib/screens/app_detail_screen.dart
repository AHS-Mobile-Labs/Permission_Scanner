import 'package:flutter/material.dart';
import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_scanner/models/app_info.dart';
import 'package:permission_scanner/utils/app_colors.dart';
import 'package:permission_scanner/utils/sdk_display.dart';
import 'package:permission_scanner/utils/permission_database.dart';
import 'package:permission_scanner/widgets/permission_item.dart';
import 'package:permission_scanner/widgets/risk_badge.dart';
import 'package:permission_scanner/widgets/permission_verification_dialog.dart';
import 'package:permission_scanner/services/permission_justification_service.dart';
import 'package:permission_scanner/services/app_providers.dart';
import 'package:permission_scanner/services/cache_service.dart';
import 'package:permission_scanner/services/privacy_assistant_service.dart';
import 'package:permission_scanner/services/permission_scanner_service.dart';

class AppDetailScreen extends ConsumerStatefulWidget {
  final AppInfo app;

  const AppDetailScreen({super.key, required this.app});

  @override
  ConsumerState<AppDetailScreen> createState() => _AppDetailScreenState();
}

class _AppDetailScreenState extends ConsumerState<AppDetailScreen>
    with WidgetsBindingObserver {
  late CacheService cacheService;
  late List<String> appCapabilities;
  late Map<String, dynamic> permissionAnalysis;
  bool showDeveloperPermissions = false;
  bool _pendingExternalRefresh = false;
  String _permFilter = 'all'; // 'all' | 'dangerous' | 'unjustified'
  String _permQuery = '';
  final TextEditingController _permSearchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    cacheService = ref.read(cacheServiceProvider);
    appCapabilities = [];
    permissionAnalysis = {
      'justifiedPermissions': <String>[],
      'unjustifiedPermissions': <String>[],
      'justifiedCount': 0,
      'unjustifiedCount': 0,
    };
    _initializeData();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _permSearchController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _pendingExternalRefresh) {
      _pendingExternalRefresh = false;
      _refreshAfterExternalAction();
    }
  }

  Future<void> _refreshAfterExternalAction() async {
    await ref.read(installedAppsProvider.notifier).forceRefresh();
    if (!mounted) return;
    final apps = ref.read(installedAppsProvider).valueOrNull;
    if (apps != null &&
        apps.isNotEmpty &&
        !apps.any((a) => a.packageName == widget.app.packageName)) {
      Navigator.of(context).pop();
    }
  }

  void _initializeData() async {
    await cacheService.init();
    appCapabilities = await cacheService.getAppCapabilities(
      widget.app.packageName,
    );
    permissionAnalysis = PermissionJustificationService.analyzePermissions(
      widget.app.permissions,
      appCapabilities,
    );
    if (!mounted) return;
    setState(() {});
  }

  void _showVerificationDialog() {
    showDialog(
      context: context,
      builder: (_) => PermissionVerificationDialog(
        app: widget.app,
        cacheService: cacheService,
      ),
    ).then((result) {
      if (!mounted) return;
      if (result != null) {
        appCapabilities = result;
        permissionAnalysis = PermissionJustificationService.analyzePermissions(
          widget.app.permissions,
          appCapabilities,
        );
        setState(() {});
      }
    });
  }

  Future<void> _shareAppReport() async {
    final summary = PrivacyAssistantService.buildPlainLanguageSummary(
      widget.app,
    );
    await PermissionScannerService().shareText(
      title: '${widget.app.appName} privacy report',
      text: summary,
    );
  }

  List<String> _getFilteredPermissions() {
    var perms = showDeveloperPermissions
        ? widget.app.permissions
        : widget.app.permissions.where((permission) {
            return dangerousPermissions.contains(permission) ||
                permissionDatabase.containsKey(permission);
          }).toList();

    if (_permFilter == 'dangerous') {
      perms = perms.where((p) => dangerousPermissions.contains(p)).toList();
    } else if (_permFilter == 'unjustified') {
      final justified = Set<String>.from(
        permissionAnalysis['justifiedPermissions'] as List<String>,
      );
      perms = perms
          .where(
            (p) =>
                dangerousPermissions.contains(p) && !justified.contains(p),
          )
          .toList();
    }

    final query = _permQuery.trim().toLowerCase();
    if (query.isNotEmpty) {
      perms = perms.where((p) {
        final info = permissionDatabase[p];
        return p.toLowerCase().contains(query) ||
            (info?.displayName.toLowerCase().contains(query) ?? false) ||
            (info?.description.toLowerCase().contains(query) ?? false);
      }).toList();
    }
    return perms;
  }

  List<String> _getDangerousPerms(List<String> perms) =>
      perms.where((p) => dangerousPermissions.contains(p)).toList();

  List<String> _getNormalPerms(List<String> perms) => perms
      .where(
        (p) =>
            !dangerousPermissions.contains(p) &&
            permissionDatabase.containsKey(p),
      )
      .toList();

  List<String> _getOtherPerms(List<String> perms) => perms
      .where(
        (p) =>
            !dangerousPermissions.contains(p) &&
            !permissionDatabase.containsKey(p),
      )
      .toList();

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final watchlist = ref.watch(watchlistProvider);
    final isBookmarked = watchlist.contains(widget.app.packageName);
    final filteredPerms = _getFilteredPermissions();
    final dangerousPerms = _getDangerousPerms(filteredPerms);
    final normalPerms = _getNormalPerms(filteredPerms);
    final otherPerms = showDeveloperPermissions
        ? _getOtherPerms(filteredPerms)
        : <String>[];

    return Scaffold(
      appBar: AppBar(
        title: const Text('App Details'),
        actions: [
          IconButton(
            onPressed: () {
              ref
                  .read(watchlistProvider.notifier)
                  .toggle(widget.app.packageName);
            },
            icon: Icon(
              isBookmarked
                  ? Icons.bookmark_rounded
                  : Icons.bookmark_outline_rounded,
              color: isBookmarked ? colors.primary : null,
            ),
            tooltip:
                isBookmarked ? 'Remove from Watchlist' : 'Add to Watchlist',
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // App header card
            Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: colors.cardBackground,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: colors.divider),
              ),
              child: Column(
                children: [
                  // App icon
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: colors.surfaceVariant,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child:
                        widget.app.iconPath != null &&
                            widget.app.iconPath!.isNotEmpty &&
                            widget.app.iconPath!.startsWith('/')
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(18),
                            child: Image.file(
                              File(widget.app.iconPath!),
                              fit: BoxFit.cover,
                              filterQuality: FilterQuality.medium,
                              cacheWidth: 144,
                              errorBuilder: (_, _, _) => Icon(
                                Icons.apps_rounded,
                                size: 36,
                                color: colors.primary,
                              ),
                            ),
                          )
                        : Icon(
                            Icons.apps_rounded,
                            size: 36,
                            color: colors.primary,
                          ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    widget.app.appName,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: colors.textDark,
                      letterSpacing: 0,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.app.packageName,
                    style: TextStyle(
                      color: colors.textLight,
                      fontSize: 12,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 18),
                  // Info chips row
                  Row(
                    children: [
                      Expanded(
                        child: _infoChip(
                          colors,
                          '${widget.app.permissions.length}',
                          'Total',
                          colors.primary,
                          colors.primaryContainer,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _infoChip(
                          colors,
                          '${widget.app.dangerousPermissionCount}',
                          'Dangerous',
                          colors.riskDangerous,
                          colors.riskDangerousContainer,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            vertical: 12,
                            horizontal: 4,
                          ),
                          decoration: BoxDecoration(
                            color: _riskBgColor(colors, widget.app.riskLevel),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            children: [
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: RiskBadge(
                                  riskLevel: widget.app.riskLevel,
                                  compact: true,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Risk Level',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: colors.textLight,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  // Verify button
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _showVerificationDialog,
                      icon: const Icon(Icons.verified_user_rounded, size: 18),
                      label: const Text('Verify App'),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            _pendingExternalRefresh = true;
                            final opened = await PermissionScannerService()
                                .openAppInfoSettings(widget.app.packageName);
                            if (!opened) {
                              _pendingExternalRefresh = false;
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Could not open Android App Info.',
                                    ),
                                  ),
                                );
                              }
                            }
                          },
                          icon: const Icon(Icons.tune_rounded, size: 17),
                          label: const Text('App Info'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: colors.textDark,
                            side: BorderSide(color: colors.divider),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 11),
                          ),
                        ),
                      ),
                      if (!widget.app.isSystemApp) ...[
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              _pendingExternalRefresh = true;
                              final started = await PermissionScannerService()
                                  .uninstallApp(widget.app.packageName);
                              if (!started) {
                                _pendingExternalRefresh = false;
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Unable to launch uninstall dialog.',
                                      ),
                                    ),
                                  );
                                }
                              }
                            },
                            icon: Icon(
                              Icons.delete_outline_rounded,
                              size: 17,
                              color: colors.riskDangerous,
                            ),
                            label: Text(
                              'Uninstall',
                              style: TextStyle(color: colors.riskDangerous),
                            ),
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(
                                color: colors.riskDangerous.withValues(
                                  alpha: 0.35,
                                ),
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 11),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),

            _buildIntelligencePanel(colors),
            _buildSdkPanel(colors),
            _buildAssistantPanel(colors),
            _buildTrackerPanel(colors),
            if (widget.app.malwareIndicators.isNotEmpty)
              _buildMalwarePanel(colors),

            // Unverified prompt banner
            if (appCapabilities.isEmpty &&
                widget.app.dangerousPermissionCount > 0)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: InkWell(
                  onTap: _showVerificationDialog,
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: colors.primaryContainer.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: colors.primary.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.verified_user_outlined,
                          color: colors.primary,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Verify expected features',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: colors.textDark,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Mark what ${widget.app.appName} actually does to highlight unexplained permissions.',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: colors.textMedium,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          color: colors.primary,
                        ),
                      ],
                    ),
                  ),
                ),
              ),

            // Verified capabilities
            if (appCapabilities.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: colors.riskSafeContainer,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: colors.riskSafe.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.check_circle_rounded,
                            color: colors.riskSafe,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Verified Capabilities',
                              style: TextStyle(
                                color: colors.riskSafe,
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${permissionAnalysis['justifiedCount']}/${widget.app.permissions.length} justified',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: colors.riskSafe,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: appCapabilities
                            .map(
                              (cap) => Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: colors.cardBackground,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  cap,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: colors.riskSafe,
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    ],
                  ),
                ),
              ),

            // Permissions header
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Permissions (${filteredPerms.length})',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: colors.textDark,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () {
                      setState(() {
                        showDeveloperPermissions = !showDeveloperPermissions;
                      });
                    },
                    icon: Icon(
                      showDeveloperPermissions
                          ? Icons.visibility_off_rounded
                          : Icons.visibility_rounded,
                      size: 16,
                    ),
                    label: Text(
                      showDeveloperPermissions ? 'Hide Dev' : 'Show Dev',
                      style: const TextStyle(fontSize: 12),
                    ),
                    style: TextButton.styleFrom(
                      foregroundColor: colors.textMedium,
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                ],
              ),
            ),

            // Inline permission search & filter
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Column(
                children: [
                  TextField(
                    controller: _permSearchController,
                    onChanged: (value) => setState(() => _permQuery = value),
                    style: TextStyle(color: colors.textDark, fontSize: 13),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: colors.cardBackground,
                      hintText: 'Filter permissions...',
                      hintStyle: TextStyle(
                        color: colors.textLight,
                        fontSize: 13,
                      ),
                      prefixIcon: Icon(
                        Icons.search_rounded,
                        color: colors.textLight,
                        size: 18,
                      ),
                      suffixIcon: _permQuery.isEmpty
                          ? null
                          : IconButton(
                              icon: Icon(
                                Icons.close_rounded,
                                color: colors.textLight,
                                size: 18,
                              ),
                              onPressed: () {
                                _permSearchController.clear();
                                setState(() => _permQuery = '');
                              },
                            ),
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: colors.divider),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                          color: colors.primary,
                          width: 1.3,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      _permFilterChip(colors, 'all', 'All'),
                      _permFilterChip(colors, 'dangerous', 'Dangerous'),
                      _permFilterChip(colors, 'unjustified', 'Unjustified'),
                    ],
                  ),
                ],
              ),
            ),

            // Dangerous permissions section
            if (dangerousPerms.isNotEmpty) ...[
              _sectionHeader(
                'Dangerous',
                dangerousPerms.length,
                colors.riskDangerous,
                Icons.error_rounded,
              ),
              ...dangerousPerms.map(
                (permName) => _buildPermissionRow(colors, permName),
              ),
            ],

            // Normal permissions section
            if (normalPerms.isNotEmpty) ...[
              _sectionHeader(
                'Standard',
                normalPerms.length,
                colors.riskSafe,
                Icons.check_circle_rounded,
              ),
              ...normalPerms.map(
                (permName) => _buildPermissionRow(colors, permName),
              ),
            ],

            // Other permissions (dev mode)
            if (otherPerms.isNotEmpty) ...[
              _sectionHeader(
                'Other',
                otherPerms.length,
                colors.textLight,
                Icons.code_rounded,
              ),
              ...otherPerms.map(
                (permName) => _buildUnknownPermRow(colors, permName),
              ),
            ],

            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildIntelligencePanel(AppPalette colors) {
    final signals = widget.app.riskSignals.take(5).toList();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: colors.cardBackground,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: colors.divider),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _scoreRing(colors, widget.app.privacyScore, 58),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Privacy Intelligence',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: colors.textDark,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${widget.app.trackers.length} SDKs · ${widget.app.serviceCount} services · ${widget.app.receiverCount} receivers',
                        style: TextStyle(
                          fontSize: 12,
                          color: colors.textLight,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: _shareAppReport,
                  icon: const Icon(Icons.ios_share_rounded, size: 20),
                  tooltip: 'Share report',
                ),
              ],
            ),
            if (signals.isNotEmpty) ...[
              const SizedBox(height: 14),
              ...signals.map((s) => _signalRow(colors, s)),
            ] else ...[
              const SizedBox(height: 12),
              Text(
                'No major risk signals detected by the offline scanner.',
                style: TextStyle(
                  color: colors.textMedium,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSdkPanel(AppPalette colors) {
    final app = widget.app;
    final targetColor = _sdkStatusColor(colors, app.targetSdkVersion);
    final compileValue = SdkDisplay.compileValue(
      app.compileSdkVersion,
      app.compileSdkCodename,
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: colors.cardBackground,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: colors.divider),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.android_rounded,
                  color: colors.primary,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Android SDK Profile',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: colors.textDark,
                    ),
                  ),
                ),
                _sdkStatusPill(
                  SdkDisplay.targetPosture(app.targetSdkVersion),
                  targetColor,
                ),
              ],
            ),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, constraints) {
                final width = (constraints.maxWidth - 12) / 2;
                return Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    _sdkTile(
                      colors,
                      'Target',
                      SdkDisplay.apiValue(app.targetSdkVersion),
                      targetColor,
                      width,
                    ),
                    _sdkTile(
                      colors,
                      'Minimum',
                      SdkDisplay.apiValue(app.minSdkVersion),
                      colors.primary,
                      width,
                    ),
                    _sdkTile(
                      colors,
                      'Compiled With',
                      compileValue,
                      colors.textMedium,
                      width,
                    ),
                    _sdkTile(
                      colors,
                      'Compatibility',
                      app.minSdkVersion > 0 && app.targetSdkVersion > 0
                          ? '${SdkDisplay.compactApiValue(app.minSdkVersion)} to ${SdkDisplay.compactApiValue(app.targetSdkVersion)}'
                          : 'Range unavailable',
                      colors.secondary,
                      width,
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 12),
            Text(
              SdkDisplay.targetNote(app.targetSdkVersion),
              style: TextStyle(
                color: colors.textMedium,
                fontSize: 12,
                height: 1.35,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAssistantPanel(AppPalette colors) {
    final summary = PrivacyAssistantService.buildPlainLanguageSummary(
      widget.app,
    );
    final recommendations = PrivacyAssistantService.recommendations(widget.app);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              colors.primary.withValues(alpha: 0.12),
              colors.secondary.withValues(alpha: 0.08),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: colors.primary.withValues(alpha: 0.18)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.psychology_alt_rounded,
                  color: colors.primary,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(
                  'AI Privacy Assistant',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: colors.textDark,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              summary.split('\n').first,
              style: TextStyle(
                color: colors.textMedium,
                fontSize: 12,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 10),
            ...recommendations
                .take(3)
                .map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.check_circle_rounded,
                          color: colors.primary,
                          size: 15,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            item,
                            style: TextStyle(
                              color: colors.textDark,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              height: 1.3,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }

  Widget _buildTrackerPanel(AppPalette colors) {
    final categoryCounts = <String, int>{};
    for (final tracker in widget.app.trackers) {
      categoryCounts[tracker.category] =
          (categoryCounts[tracker.category] ?? 0) + 1;
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: colors.cardBackground,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: colors.divider),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.radar_rounded,
                  color: colors.secondary,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Tracker & SDK Scanner',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: colors.textDark,
                    ),
                  ),
                ),
                _sdkStatusPill(
                  '${widget.app.trackers.length} found',
                  widget.app.trackers.isEmpty
                      ? colors.riskSafe
                      : colors.secondary,
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (widget.app.trackers.isEmpty) ...[
              Text(
                'No known tracker SDK signatures were found in the latest scan.',
                style: TextStyle(
                  color: colors.textMedium,
                  fontSize: 12,
                  height: 1.35,
                  fontWeight: FontWeight.w500,
                ),
              ),
              if (widget.app.staticAnalysisLimitReached) ...[
                const SizedBox(height: 8),
                Text(
                  'The APK scan hit its safety limit, so absence of a match is not a guarantee.',
                  style: TextStyle(
                    color: colors.riskMedium,
                    fontSize: 12,
                    height: 1.35,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ] else ...[
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: categoryCounts.entries
                    .map(
                      (entry) => _categoryPill(
                        '${entry.key} ${entry.value}',
                        colors.secondary,
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 12),
              ...widget.app.trackers.map((t) => _trackerSdkCard(colors, t)),
            ],
          ],
        ),
      ),
    );
  }

  Widget _trackerSdkCard(AppPalette colors, TrackerInfo tracker) {
    final riskColor = _trackerRiskColor(colors, tracker.riskWeight);
    final confidenceLabel = tracker.confidence > 0
        ? '${tracker.confidence}% match'
        : 'Inferred';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surfaceVariant,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.divider),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: riskColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(Icons.hub_rounded, color: riskColor, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        tracker.name,
                        style: TextStyle(
                          color: colors.textDark,
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _categoryPill(confidenceLabel, riskColor),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${tracker.category} · ${_trackerRiskLabel(tracker.riskWeight)}',
                  style: TextStyle(
                    color: riskColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  tracker.purpose,
                  style: TextStyle(
                    color: colors.textMedium,
                    fontSize: 12,
                    height: 1.3,
                  ),
                ),
                if (tracker.evidence.isNotEmpty) ...[
                  const SizedBox(height: 5),
                  Text(
                    tracker.evidence,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: colors.textLight,
                      fontSize: 11,
                      fontFamily: 'monospace',
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _categoryPill(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }

  Color _trackerRiskColor(AppPalette colors, int weight) {
    if (weight >= 8) return colors.riskDangerous;
    if (weight >= 6) return colors.riskMedium;
    return colors.primary;
  }

  String _trackerRiskLabel(int weight) {
    if (weight >= 8) return 'high privacy impact';
    if (weight >= 6) return 'medium privacy impact';
    return 'low privacy impact';
  }

  Widget _buildMalwarePanel(AppPalette colors) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: colors.riskCriticalContainer.withValues(alpha: 0.65),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: colors.riskCritical.withValues(alpha: 0.2),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.shield_outlined,
                  color: colors.riskCritical,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(
                  'Heuristic Security Signals',
                  style: TextStyle(
                    color: colors.riskCritical,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Static analysis detected patterns that warrant review. These are heuristic indicators, not definitive proof of malicious behavior.',
              style: TextStyle(
                color: colors.textLight,
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 10),
            ...widget.app.malwareIndicators.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  item,
                  style: TextStyle(
                    color: colors.textDark,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sdkTile(
    AppPalette colors,
    String label,
    String value,
    Color color,
    double width,
  ) {
    return SizedBox(
      width: width,
      child: Container(
        constraints: const BoxConstraints(minHeight: 78),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.16)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              label,
              style: TextStyle(
                color: colors.textLight,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              value,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: 13,
                fontWeight: FontWeight.w900,
                height: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sdkStatusPill(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }

  Widget _scoreRing(AppPalette colors, int score, double size) {
    final color = _scoreColor(colors, score);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: score / 100),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (context, value, _) {
        return SizedBox(
          width: size,
          height: size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CircularProgressIndicator(
                value: value,
                strokeWidth: 5,
                strokeCap: StrokeCap.round,
                backgroundColor: colors.divider,
                valueColor: AlwaysStoppedAnimation(color),
              ),
              Text(
                '${(value * 100).round()}',
                style: TextStyle(
                  color: color,
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _signalRow(AppPalette colors, RiskSignal signal) {
    final color = _signalColor(colors, signal.severity);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.bolt_rounded, color: color, size: 17),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  signal.title,
                  style: TextStyle(
                    color: colors.textDark,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  signal.description,
                  style: TextStyle(
                    color: colors.textLight,
                    fontSize: 11,
                    height: 1.25,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color _scoreColor(AppPalette colors, int score) {
    if (score >= 85) return colors.riskSafe;
    if (score >= 65) return colors.riskMedium;
    if (score >= 40) return colors.riskDangerous;
    return colors.riskCritical;
  }

  Color _sdkStatusColor(AppPalette colors, int targetApi) {
    if (targetApi <= 0) return colors.textLight;
    if (targetApi >= 35) return colors.riskSafe;
    if (targetApi >= 33) return colors.primary;
    if (targetApi >= 29) return colors.riskMedium;
    return colors.riskDangerous;
  }

  Color _signalColor(AppPalette colors, String severity) {
    switch (severity) {
      case 'critical':
        return colors.riskCritical;
      case 'high':
        return colors.riskDangerous;
      case 'medium':
        return colors.riskMedium;
      default:
        return colors.primary;
    }
  }

  Widget _infoChip(
    AppPalette colors,
    String value,
    String label,
    Color color,
    Color bg,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              maxLines: 1,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: color,
                letterSpacing: 0,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              color: colors.textLight,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Color _riskBgColor(AppPalette colors, RiskLevel level) {
    switch (level) {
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

  Widget _permFilterChip(AppPalette colors, String value, String label) {
    final selected = _permFilter == value;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      selectedColor: colors.primaryContainer,
      backgroundColor: colors.surfaceVariant,
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: selected ? colors.primary : colors.textMedium,
      ),
      side: BorderSide(
        color: selected
            ? colors.primary.withValues(alpha: 0.3)
            : colors.divider,
      ),
      onSelected: (_) => setState(() => _permFilter = value),
    );
  }

  Widget _sectionHeader(String title, int count, Color color, IconData icon) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Row(
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Text(
            '$title ($count)',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPermissionRow(AppPalette colors, String permissionName) {
    final permissionInfo = permissionDatabase[permissionName];
    final isJustified =
        (permissionAnalysis['justifiedPermissions'] as List<String>).contains(
          permissionName,
        );

    if (permissionInfo == null) {
      return _buildUnknownPermRow(
        colors,
        permissionName,
        isJustified: isJustified,
      );
    }

    return PermissionItem(permission: permissionInfo, isJustified: isJustified);
  }

  Widget _buildUnknownPermRow(
    AppPalette colors,
    String permissionName, {
    bool isJustified = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isJustified
              ? colors.riskSafeContainer.withValues(alpha: 0.5)
              : colors.cardBackground,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: colors.divider),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: colors.surfaceVariant,
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(
                Icons.extension_rounded,
                size: 18,
                color: colors.textLight,
              ),
            ),
            const SizedBox(width: 12),
            if (isJustified)
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: Icon(
                  Icons.check_circle_rounded,
                  size: 14,
                  color: colors.riskSafe,
                ),
              ),
            Expanded(
              child: Text(
                permissionName.split('.').last,
                style: TextStyle(
                  fontSize: 12,
                  color: colors.textMedium,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
