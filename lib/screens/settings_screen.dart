import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:permission_scanner/screens/about_screen.dart';
import 'package:permission_scanner/screens/privacy_policy_screen.dart';
import 'package:permission_scanner/services/app_logger.dart';
import 'package:permission_scanner/services/app_providers.dart';
import 'package:permission_scanner/services/permission_scanner_service.dart';
import 'package:permission_scanner/utils/app_colors.dart';
import 'package:url_launcher/url_launcher.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen>
    with WidgetsBindingObserver {
  bool _notificationsEnabled = true;
  bool _isLoadingCache = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkNotificationStatus();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkNotificationStatus();
    }
  }

  Future<void> _checkNotificationStatus() async {
    try {
      final status = await Permission.notification.status;
      final prefEnabled = await ref
          .read(cacheServiceProvider)
          .isPermissionAlertsEnabled();
      if (mounted) {
        setState(() {
          _notificationsEnabled = prefEnabled && status.isGranted;
        });
      }
    } catch (e) {
      AppLogger.info('Could not check notification status: $e');
    }
  }

  Future<void> _toggleNotifications(bool value) async {
    final cacheService = ref.read(cacheServiceProvider);
    if (value) {
      final status = await Permission.notification.request();
      final granted = status.isGranted;
      await cacheService.setPermissionAlertsEnabled(granted);
      if (mounted) {
        setState(() {
          _notificationsEnabled = granted;
        });
        if (status.isPermanentlyDenied) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text(
                'Notifications are disabled in system settings.',
              ),
              action: SnackBarAction(
                label: 'Settings',
                onPressed: () => openAppSettings(),
              ),
            ),
          );
        }
      }
    } else {
      await cacheService.setPermissionAlertsEnabled(false);
      if (!mounted) return;
      setState(() {
        _notificationsEnabled = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Permission change alerts turned off.'),
        ),
      );
    }
  }

  Future<void> _handleClearCache() async {
    setState(() => _isLoadingCache = true);
    try {
      final cacheService = ref.read(cacheServiceProvider);
      await cacheService.init();
      await cacheService.clearCache();

      final scannerService = ref.read(permissionScannerServiceProvider);
      await scannerService.clearNativeIconCache();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('App cache cleared successfully.')),
        );
      }

      await ref.read(installedAppsProvider.notifier).forceRefresh();
    } catch (e, stackTrace) {
      AppLogger.error('Failed to clear cache', e, stackTrace);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error clearing cache: $e')));
      }
    } finally {
      if (mounted) {
        setState(() => _isLoadingCache = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final themeMode = ref.watch(themeModeProvider);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        _sectionHeader(colors, 'Appearance'),
        _card(colors, [
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Theme',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: colors.textDark,
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<ThemeMode>(
                    segments: const [
                      ButtonSegment(
                        value: ThemeMode.system,
                        label: Text('System'),
                        icon: Icon(Icons.brightness_auto_rounded, size: 16),
                      ),
                      ButtonSegment(
                        value: ThemeMode.light,
                        label: Text('Light'),
                        icon: Icon(Icons.light_mode_outlined, size: 16),
                      ),
                      ButtonSegment(
                        value: ThemeMode.dark,
                        label: Text('Dark'),
                        icon: Icon(Icons.dark_mode_outlined, size: 16),
                      ),
                    ],
                    selected: {themeMode},
                    showSelectedIcon: false,
                    onSelectionChanged: (selection) {
                      ref
                          .read(themeModeProvider.notifier)
                          .setThemeMode(selection.first);
                    },
                  ),
                ),
              ],
            ),
          ),
        ]),
        const SizedBox(height: 20),

        _sectionHeader(colors, 'Alerts & Monitoring'),
        _card(colors, [
          SwitchListTile(
            value: _notificationsEnabled,
            onChanged: _toggleNotifications,
            activeThumbColor: colors.primary,
            activeTrackColor: colors.primaryContainer,
            title: Text(
              'Permission Change Alerts',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: colors.textDark,
              ),
            ),
            subtitle: Text(
              'Notify when an installed application acquires new sensitive permissions after an update.',
              style: TextStyle(fontSize: 12, color: colors.textLight),
            ),
          ),
        ]),
        const SizedBox(height: 20),

        _sectionHeader(colors, 'Storage & Cache Management'),
        _card(colors, [
          ListTile(
            leading: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: colors.primaryContainer,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                Icons.cleaning_services_rounded,
                color: colors.primary,
                size: 20,
              ),
            ),
            title: Text(
              'Clear Application Cache',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: colors.textDark,
              ),
            ),
            subtitle: Text(
              'Resets local database cache and cached package icons. Triggers a fresh device scan.',
              style: TextStyle(fontSize: 12, color: colors.textLight),
            ),
            trailing: _isLoadingCache
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(
                    Icons.chevron_right_rounded,
                    color: colors.textLight,
                  ),
            onTap: _isLoadingCache ? null : _handleClearCache,
          ),
        ]),
        const SizedBox(height: 20),

        _sectionHeader(colors, 'Privacy & Policy'),
        _card(colors, [
          ListTile(
            leading: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: colors.riskSafeContainer,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                Icons.privacy_tip_outlined,
                color: colors.riskSafe,
                size: 20,
              ),
            ),
            title: Text(
              'Privacy Policy',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: colors.textDark,
              ),
            ),
            subtitle: Text(
              'Read our commitment to zero-telemetry offline analysis.',
              style: TextStyle(fontSize: 12, color: colors.textLight),
            ),
            trailing: Icon(
              Icons.chevron_right_rounded,
              color: colors.textLight,
            ),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const PrivacyPolicyScreen()),
              );
            },
          ),
        ]),
        const SizedBox(height: 20),

        _sectionHeader(colors, 'About Application'),
        _card(colors, [
          ListTile(
            leading: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: colors.surfaceVariant,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                Icons.info_outline_rounded,
                color: colors.textDark,
                size: 20,
              ),
            ),
            title: Text(
              'About Permission Scanner',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: colors.textDark,
              ),
            ),
            subtitle: Text(
              'Version 1.0.5 (Build 6) · Open Source Security Audit Tool',
              style: TextStyle(fontSize: 12, color: colors.textLight),
            ),
            trailing: Icon(
              Icons.chevron_right_rounded,
              color: colors.textLight,
            ),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AboutScreen()),
              );
            },
          ),
          Divider(height: 1, indent: 64, color: colors.divider),
          ListTile(
            leading: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: colors.surfaceVariant,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                Icons.share_outlined,
                color: colors.textDark,
                size: 20,
              ),
            ),
            title: Text(
              'Share Permission Scanner',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: colors.textDark,
              ),
            ),
            subtitle: Text(
              'Share the Google Play Store link with friends',
              style: TextStyle(fontSize: 12, color: colors.textLight),
            ),
            trailing: Icon(
              Icons.chevron_right_rounded,
              color: colors.textLight,
            ),
            onTap: () {
              PermissionScannerService().shareText(
                title: 'Permission Scanner',
                text:
                    'Check what permissions and trackers your Android apps use — 100% offline and open source:\n$playStoreUrl',
              );
            },
          ),
          Divider(height: 1, indent: 64, color: colors.divider),
          ListTile(
            leading: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: colors.surfaceVariant,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                Icons.code_rounded,
                color: colors.textDark,
                size: 20,
              ),
            ),
            title: Text(
              'GitHub Source Code',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: colors.textDark,
              ),
            ),
            subtitle: Text(
              'github.com/AHS-Mobile-Labs/Permission_Scanner',
              style: TextStyle(fontSize: 12, color: colors.textLight),
            ),
            trailing: Icon(
              Icons.open_in_new_rounded,
              size: 18,
              color: colors.textLight,
            ),
            onTap: () async {
              final uri = Uri.parse(
                'https://github.com/AHS-Mobile-Labs/Permission_Scanner',
              );
              try {
                final launched = await launchUrl(
                  uri,
                  mode: LaunchMode.externalApplication,
                );
                if (!launched && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Could not open browser.')),
                  );
                }
              } catch (_) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Could not open browser.')),
                  );
                }
              }
            },
          ),
        ]),
        const SizedBox(height: 24),

        // Offline guarantee callout
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: colors.riskSafeContainer.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: colors.riskSafe.withValues(alpha: 0.2),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.lock_outline_rounded,
                color: colors.riskSafe,
                size: 18,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '100% Offline & Private: Permission Scanner runs entirely on-device. No telemetry, identifiers, or package lists are transmitted to any server.',
                  style: TextStyle(
                    fontSize: 11,
                    color: colors.riskSafe.withValues(alpha: 0.9),
                    fontWeight: FontWeight.w600,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _sectionHeader(AppPalette colors, String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w800,
          color: colors.textLight,
          letterSpacing: 0.3,
        ),
      ),
    );
  }

  Widget _card(AppPalette colors, List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.divider),
      ),
      child: Column(children: children),
    );
  }
}
