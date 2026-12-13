import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:permission_scanner/models/app_info.dart';
import 'package:permission_scanner/services/app_logger.dart';
import 'package:permission_scanner/services/cache_service.dart';
import 'package:permission_scanner/utils/permission_database.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  FlutterLocalNotificationsPlugin? _flutterLocalNotificationsPlugin;
  bool _isInitialized = false;
  Future<void>? _initFuture;
  void Function(String payload)? _onNotificationTap;
  String? _pendingPayload;

  static const AndroidNotificationChannel _permissionChangesChannel =
      AndroidNotificationChannel(
        'permission_changes',
        'Permission Change Alerts',
        description:
            'Alerts when installed apps add new permissions after an update',
        importance: Importance.high,
      );

  static const AndroidNotificationChannel _highRiskAppsChannel =
      AndroidNotificationChannel(
        'high_risk_apps',
        'High Risk Apps',
        description: 'Notifications for apps with dangerous permissions',
        importance: Importance.high,
      );

  static const AndroidNotificationChannel _reportExportsChannel =
      AndroidNotificationChannel(
        'report_exports',
        'Report Exports',
        description:
            'Confirmation notifications when JSON or PDF reports are saved',
        importance: Importance.defaultImportance,
      );

  NotificationService._internal();

  factory NotificationService() {
    return _instance;
  }

  /// Deterministic positive 31-bit integer ID for Android NotificationManager.
  @visibleForTesting
  static int stableNotificationId(String key) {
    var hash = 0x811c9dc5;
    for (final unit in key.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0xffffffff;
    }
    return hash & 0x7fffffff;
  }

  void setOnNotificationTap(void Function(String payload) handler) {
    _onNotificationTap = handler;
    final pending = _pendingPayload;
    if (pending != null && pending.isNotEmpty) {
      _pendingPayload = null;
      handler(pending);
    }
  }

  void _handleNotificationResponse(NotificationResponse response) {
    final payload = response.payload;
    if (payload == null || payload.isEmpty) return;
    final handler = _onNotificationTap;
    if (handler != null) {
      handler(payload);
    } else {
      _pendingPayload = payload;
    }
  }

  Future<void> init() {
    if (_isInitialized) return Future.value();
    final activeInit = _initFuture;
    if (activeInit != null) return activeInit;
    final future = _performInit();
    _initFuture = future;
    return future;
  }

  Future<void> _performInit() async {
    try {
      final plugin = FlutterLocalNotificationsPlugin();

      const androidSettings = AndroidInitializationSettings(
        '@drawable/ic_stat_notification',
      );

      const initSettings = InitializationSettings(android: androidSettings);

      await plugin.initialize(
        initSettings,
        onDidReceiveNotificationResponse: _handleNotificationResponse,
      );

      final androidPlugin = plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (androidPlugin != null) {
        await androidPlugin.createNotificationChannel(_permissionChangesChannel);
        await androidPlugin.createNotificationChannel(_highRiskAppsChannel);
        await androidPlugin.createNotificationChannel(_reportExportsChannel);
      }

      final launchDetails = await plugin.getNotificationAppLaunchDetails();
      final launchPayload = launchDetails?.notificationResponse?.payload;
      if ((launchDetails?.didNotificationLaunchApp ?? false) &&
          launchPayload != null &&
          launchPayload.isNotEmpty) {
        _pendingPayload = launchPayload;
      }

      _flutterLocalNotificationsPlugin = plugin;
      _isInitialized = true;
    } catch (e, stackTrace) {
      _initFuture = null;
      AppLogger.error('Error initializing notifications', e, stackTrace);
    }
  }

  /// Request notification permission separately from init so it doesn't
  /// block startup with a system dialog.
  Future<bool> requestPermission() async {
    return _requestNotificationPermission();
  }

  Future<bool> _requestNotificationPermission() async {
    try {
      final status = await Permission.notification.request();
      if (status.isDenied) {
        AppLogger.info('Notification permission denied');
      } else if (status.isPermanentlyDenied) {
        AppLogger.info('Notification permission permanently denied');
      } else if (status.isGranted) {
        AppLogger.info('Notification permission granted');
      }
      return status.isGranted;
    } catch (e, stackTrace) {
      AppLogger.error(
        'Error requesting notification permission',
        e,
        stackTrace,
      );
      return false;
    }
  }

  Future<bool> _canPostNotification({bool checkAlertPreference = false}) async {
    if (!_isInitialized) await init();

    if (checkAlertPreference) {
      final alertsEnabled = await CacheService().isPermissionAlertsEnabled();
      if (!alertsEnabled) {
        AppLogger.info('Permission alerts disabled by user; skipping');
        return false;
      }
    }

    final status = await Permission.notification.status;
    if (!status.isGranted) {
      AppLogger.info(
        'Notification permission not granted; skipping notification',
      );
      return false;
    }
    return true;
  }

  Future<void> showHighRiskAppNotification({
    required String appName,
    required int dangerousPermissionCount,
    required String packageName,
  }) async {
    try {
      if (!await _canPostNotification(checkAlertPreference: true)) return;

      const androidDetails = AndroidNotificationDetails(
        'high_risk_apps',
        'High Risk Apps',
        channelDescription: 'Notifications for apps with dangerous permissions',
        importance: Importance.high,
        priority: Priority.high,
        enableVibration: true,
        showProgress: false,
      );

      const notificationDetails = NotificationDetails(android: androidDetails);

      await _flutterLocalNotificationsPlugin?.show(
        stableNotificationId('high_risk_$packageName'),
        'High-Risk App Detected',
        '$appName has $dangerousPermissionCount dangerous permissions',
        notificationDetails,
        payload: 'app:$packageName',
      );
      AppLogger.info('High-risk app notification shown for $appName');
    } catch (e, stackTrace) {
      AppLogger.error(
        'Error showing high-risk app notification',
        e,
        stackTrace,
      );
    }
  }

  Future<void> showPermissionChangesDigest(
    List<PermissionChangeEvent> events,
  ) async {
    try {
      final addedEvents = events.where((e) => e.hasAddedPermissions).toList();
      if (addedEvents.isEmpty) return;

      if (!await _canPostNotification(checkAlertPreference: true)) return;

      if (addedEvents.length == 1) {
        final event = addedEvents.first;
        final firstPermission = _permissionDisplayName(
          event.addedPermissions.first,
        );
        final more = event.addedPermissions.length > 1
            ? ' and ${event.addedPermissions.length - 1} more'
            : '';

        const androidDetails = AndroidNotificationDetails(
          'permission_changes',
          'Permission Change Alerts',
          channelDescription:
              'Alerts when installed apps add new permissions after an update',
          importance: Importance.high,
          priority: Priority.high,
          showProgress: false,
        );

        await _flutterLocalNotificationsPlugin?.show(
          stableNotificationId(
            'perm_change_${event.packageName}_${event.detectedAt.millisecondsSinceEpoch}',
          ),
          'Permission changed',
          '${event.appName} added $firstPermission$more after update.',
          const NotificationDetails(android: androidDetails),
          payload: 'app:${event.packageName}',
        );
        AppLogger.info('Permission change notification shown for ${event.appName}');
        return;
      }

      final lines = addedEvents.take(5).map((event) {
        final permName = _permissionDisplayName(event.addedPermissions.first);
        final extra = event.addedPermissions.length > 1
            ? ' (+${event.addedPermissions.length - 1})'
            : '';
        return '${event.appName}: $permName$extra';
      }).toList();

      final summary = '${addedEvents.length} apps added new permissions';
      final androidDetails = AndroidNotificationDetails(
        'permission_changes',
        'Permission Change Alerts',
        channelDescription:
            'Alerts when installed apps add new permissions after an update',
        importance: Importance.high,
        priority: Priority.high,
        showProgress: false,
        styleInformation: InboxStyleInformation(
          lines,
          contentTitle: summary,
          summaryText: 'Tap to review in Permission Timeline',
        ),
      );

      await _flutterLocalNotificationsPlugin?.show(
        stableNotificationId('perm_change_digest'),
        summary,
        lines.first,
        NotificationDetails(android: androidDetails),
        payload: 'timeline',
      );
      AppLogger.info(
        'Permission change digest notification shown (${addedEvents.length} apps)',
      );
    } catch (e, stackTrace) {
      AppLogger.error(
        'Error showing permission change notification',
        e,
        stackTrace,
      );
    }
  }

  Future<void> showReportSavedNotification({
    required String fileType,
    required String path,
  }) async {
    try {
      if (!await _canPostNotification()) return;

      const androidDetails = AndroidNotificationDetails(
        'report_exports',
        'Report Exports',
        channelDescription:
            'Confirmation notifications when JSON or PDF reports are saved',
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
        showProgress: false,
      );

      await _flutterLocalNotificationsPlugin?.show(
        stableNotificationId('report_$fileType$path'),
        '$fileType report downloaded',
        'Saved to $path',
        const NotificationDetails(android: androidDetails),
        payload: 'tools',
      );
      AppLogger.info('Report saved notification shown: $fileType');
    } catch (e, stackTrace) {
      AppLogger.error('Error showing report notification', e, stackTrace);
    }
  }

  Future<void> showNotification({
    required String title,
    required String body,
    required String id,
    String? payload,
    bool checkAlertPreference = false,
  }) async {
    try {
      if (!await _canPostNotification(
        checkAlertPreference: checkAlertPreference,
      )) {
        return;
      }

      const androidDetails = AndroidNotificationDetails(
        'permission_changes',
        'Permission Change Alerts',
        channelDescription:
            'Alerts when installed apps add new permissions after an update',
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
        showProgress: false,
      );

      const notificationDetails = NotificationDetails(android: androidDetails);

      await _flutterLocalNotificationsPlugin?.show(
        stableNotificationId(id),
        title,
        body,
        notificationDetails,
        payload: payload,
      );
      AppLogger.info('Notification shown: $title');
    } catch (e, stackTrace) {
      AppLogger.error('Error showing notification', e, stackTrace);
    }
  }

  Future<void> cancelAll() async {
    try {
      if (!_isInitialized) await init();
      await _flutterLocalNotificationsPlugin?.cancelAll();
      AppLogger.info('All notifications cancelled');
    } catch (e, stackTrace) {
      AppLogger.error('Error cancelling notifications', e, stackTrace);
    }
  }

  String _permissionDisplayName(String permission) {
    return permissionDatabase[permission]?.displayName ??
        permission.split('.').last.replaceAll('_', ' ');
  }
}
