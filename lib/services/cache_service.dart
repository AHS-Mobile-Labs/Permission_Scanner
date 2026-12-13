import 'package:hive_flutter/hive_flutter.dart';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:permission_scanner/models/app_info.dart';
import 'package:permission_scanner/models/permission_justification.dart';
import 'package:permission_scanner/services/app_logger.dart';

class CacheService {
  static final CacheService _instance = CacheService._internal();
  static const String _boxName = 'apps_cache_v2';
  static const String _historyBoxName = 'permission_history';
  static const String _justificationBoxName = 'permission_justifications';
  static const String _appCapabilitiesBoxName = 'app_capabilities';
  static const String _permissionChangesBoxName = 'permission_changes';
  static const String _metaBoxName = 'cache_meta';

  Box<String>? _appsBox;
  Box<String>? _historyBox;
  Box<String>? _justificationBox;
  Box<String>? _capabilitiesBox;
  Box<String>? _permissionChangesBox;
  Box<String>? _metaBox;

  bool _initialized = false;
  Future<void>? _initFuture;
  static bool _hiveInitialized = false;

  CacheService._internal();

  factory CacheService() {
    return _instance;
  }

  Future<void> init() {
    if (_initialized) return Future.value();
    final activeInit = _initFuture;
    if (activeInit != null) return activeInit;
    final future = _performInit();
    _initFuture = future;
    return future;
  }

  Future<void> _performInit() async {
    try {
      if (!_hiveInitialized) {
        await Hive.initFlutter();
        _hiveInitialized = true;
      }
      // Only open critical boxes here. Larger/less-used boxes stay lazy so the
      // splash can render before disk-heavy history data is touched.
      _metaBox = await _openStringBox(_metaBoxName);
      _appsBox = await _openStringBox(_boxName);
      _initialized = true;
    } catch (e, stackTrace) {
      _initFuture = null;
      AppLogger.error('Error initializing cache', e, stackTrace);
    }
  }

  Future<Box<String>> _openStringBox(String name) async {
    if (Hive.isBoxOpen(name)) return Hive.box<String>(name);
    try {
      return await Hive.openBox<String>(name);
    } catch (e, stackTrace) {
      AppLogger.error(
        'Hive box "$name" failed to open; recreating it',
        e,
        stackTrace,
      );
      await Hive.deleteBoxFromDisk(name);
      return Hive.openBox<String>(name);
    }
  }

  Future<Box<String>?> _ensureAppsBoxOpen() async {
    await init();
    return _appsBox;
  }

  Future<Box<String>?> _ensureMetaBoxOpen() async {
    await init();
    return _metaBox;
  }

  Future<Box<String>?> _ensureHistoryBoxOpen() async {
    try {
      await init();
      _historyBox ??= await _openStringBox(_historyBoxName);
      return _historyBox;
    } catch (e, stackTrace) {
      AppLogger.error('Error opening permission history cache', e, stackTrace);
      return null;
    }
  }

  Future<Box<String>?> _ensureJustificationBoxOpen() async {
    try {
      await init();
      _justificationBox ??= await _openStringBox(_justificationBoxName);
      return _justificationBox;
    } catch (e, stackTrace) {
      AppLogger.error('Error opening justification cache', e, stackTrace);
      return null;
    }
  }

  Future<Box<String>?> _ensureCapabilitiesBoxOpen() async {
    try {
      await init();
      _capabilitiesBox ??= await _openStringBox(_appCapabilitiesBoxName);
      return _capabilitiesBox;
    } catch (e, stackTrace) {
      AppLogger.error('Error opening capabilities cache', e, stackTrace);
      return null;
    }
  }

  Future<Box<String>?> _ensurePermissionChangesBoxOpen() async {
    try {
      await init();
      _permissionChangesBox ??= await _openStringBox(_permissionChangesBoxName);
      return _permissionChangesBox;
    } catch (e, stackTrace) {
      AppLogger.error('Error opening permission changes cache', e, stackTrace);
      return null;
    }
  }

  // ── Apps cache (stored as JSON strings) ────────────────────────────

  Future<void> saveApps(List<AppInfo> apps) async {
    try {
      if (apps.isEmpty) return;
      final box = await _ensureAppsBoxOpen();
      if (box == null) return;

      // Encode before clearing so an error or concurrent read never leaves an empty cache.
      final batch = await compute(_encodeAppsForCache, apps);
      await box.clear();
      await box.putAll(batch);
    } catch (e, stackTrace) {
      AppLogger.error('Error saving apps to cache', e, stackTrace);
    }
  }

  List<AppInfo> getCachedApps() {
    try {
      final box = _appsBox;
      if (box == null || !box.isOpen) return [];
      final apps = <AppInfo>[];
      for (final value in box.values) {
        try {
          apps.add(AppInfo.fromJson(jsonDecode(value)));
        } catch (_) {}
      }
      return apps;
    } catch (e, stackTrace) {
      AppLogger.error('Error reading cached apps', e, stackTrace);
      return [];
    }
  }

  Future<List<AppInfo>> getCachedAppsAsync() async {
    try {
      final box = await _ensureAppsBoxOpen();
      if (box == null || !box.isOpen || box.isEmpty) return [];
      return compute(_decodeCachedApps, box.values.toList(growable: false));
    } catch (e, stackTrace) {
      AppLogger.error(
        'Error reading cached apps asynchronously',
        e,
        stackTrace,
      );
      return [];
    }
  }

  // ── Fingerprint for change detection ───────────────────────────────

  String? getCachedFingerprint() {
    try {
      final box = _metaBox;
      if (box == null || !box.isOpen) return null;
      return box.get('apps_fingerprint');
    } catch (_) {
      return null;
    }
  }

  Future<void> saveFingerprint(String fingerprint) async {
    try {
      final box = await _ensureMetaBoxOpen();
      await box?.put('apps_fingerprint', fingerprint);
    } catch (e, stackTrace) {
      AppLogger.error('Error saving fingerprint', e, stackTrace);
    }
  }

  /// Returns true if the installed apps have changed since last scan.
  bool hasAppsChanged(String currentFingerprint) {
    final cached = getCachedFingerprint();
    return cached == null || cached != currentFingerprint;
  }

  // ── Notification & Rating preferences ──────────────────────────────

  static const String _permissionAlertsEnabledKey = 'permission_alerts_enabled';
  static const String _notificationPromptedKey =
      'notification_permission_prompted';
  static const String _firstLaunchAtKey = 'first_launch_at';
  static const String _launchCountKey = 'launch_count';
  static const String _ratingStatusKey = 'rating_prompt_status';
  static const String _ratingLastShownAtKey = 'rating_prompt_last_shown_at';
  static const String _themeModeKey = 'theme_mode';
  static const String _watchlistKey = 'watchlist_packages';
  static const String _onboardingCompletedKey = 'onboarding_completed';

  Future<bool> isPermissionAlertsEnabled() async {
    try {
      final box = await _ensureMetaBoxOpen();
      final value = box?.get(_permissionAlertsEnabledKey);
      if (value == null) return true;
      return value == 'true';
    } catch (e, stackTrace) {
      AppLogger.error('Error reading notification preference', e, stackTrace);
      return true;
    }
  }

  Future<void> setPermissionAlertsEnabled(bool enabled) async {
    try {
      final box = await _ensureMetaBoxOpen();
      await box?.put(_permissionAlertsEnabledKey, enabled ? 'true' : 'false');
    } catch (e, stackTrace) {
      AppLogger.error('Error saving notification preference', e, stackTrace);
    }
  }

  Future<bool> hasPromptedNotificationPermission() async {
    try {
      final box = await _ensureMetaBoxOpen();
      return box?.get(_notificationPromptedKey) == 'true';
    } catch (_) {
      return false;
    }
  }

  Future<void> markNotificationPermissionPrompted() async {
    try {
      final box = await _ensureMetaBoxOpen();
      await box?.put(_notificationPromptedKey, 'true');
    } catch (e, stackTrace) {
      AppLogger.error(
        'Error saving notification prompt flag',
        e,
        stackTrace,
      );
    }
  }

  // ── Non-intrusive Play Store rating prompt state ───────────────────

  Future<void> recordAppLaunch({DateTime? now}) async {
    try {
      final box = await _ensureMetaBoxOpen();
      if (box == null) return;
      final timestamp = (now ?? DateTime.now()).toIso8601String();
      if (box.get(_firstLaunchAtKey) == null) {
        await box.put(_firstLaunchAtKey, timestamp);
      }
      final currentCount = int.tryParse(box.get(_launchCountKey) ?? '0') ?? 0;
      await box.put(_launchCountKey, '${currentCount + 1}');
    } catch (e, stackTrace) {
      AppLogger.error('Error recording app launch', e, stackTrace);
    }
  }

  Future<bool> shouldShowRatingPrompt({DateTime? now}) async {
    try {
      final box = await _ensureMetaBoxOpen();
      if (box == null) return false;

      final status = box.get(_ratingStatusKey) ?? 'none';
      if (status == 'rated' || status == 'dismissed') {
        return false;
      }

      final currentNow = now ?? DateTime.now();
      final firstLaunchRaw = box.get(_firstLaunchAtKey);
      if (firstLaunchRaw == null) return false;
      final firstLaunch = DateTime.tryParse(firstLaunchRaw);
      if (firstLaunch == null) return false;

      final launchCount = int.tryParse(box.get(_launchCountKey) ?? '0') ?? 0;
      // Never show on first use; require at least 3 sessions and 2 days.
      if (launchCount < 3 || currentNow.difference(firstLaunch).inDays < 2) {
        return false;
      }

      if (status == 'later') {
        final lastShownRaw = box.get(_ratingLastShownAtKey);
        final lastShown =
            lastShownRaw != null ? DateTime.tryParse(lastShownRaw) : null;
        if (lastShown != null &&
            currentNow.difference(lastShown).inDays < 14) {
          return false;
        }
      }

      return true;
    } catch (e, stackTrace) {
      AppLogger.error('Error checking rating prompt eligibility', e, stackTrace);
      return false;
    }
  }

  Future<void> setRatingPromptStatus(String status, {DateTime? now}) async {
    try {
      final box = await _ensureMetaBoxOpen();
      if (box == null) return;
      await box.put(_ratingStatusKey, status);
      await box.put(
        _ratingLastShownAtKey,
        (now ?? DateTime.now()).toIso8601String(),
      );
    } catch (e, stackTrace) {
      AppLogger.error('Error saving rating prompt status', e, stackTrace);
    }
  }

  // ── Theme Mode Preference ──────────────────────────────────────────

  Future<ThemeMode> getThemeMode() async {
    try {
      final box = await _ensureMetaBoxOpen();
      switch (box?.get(_themeModeKey)) {
        case 'light':
          return ThemeMode.light;
        case 'dark':
          return ThemeMode.dark;
        default:
          return ThemeMode.system;
      }
    } catch (_) {
      return ThemeMode.system;
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    try {
      final box = await _ensureMetaBoxOpen();
      final value = switch (mode) {
        ThemeMode.light => 'light',
        ThemeMode.dark => 'dark',
        ThemeMode.system => 'system',
      };
      await box?.put(_themeModeKey, value);
    } catch (e, stackTrace) {
      AppLogger.error('Error saving theme mode', e, stackTrace);
    }
  }

  // ── Watchlist / Bookmarked Apps ────────────────────────────────────

  Future<Set<String>> getWatchlistPackages() async {
    try {
      final box = await _ensureMetaBoxOpen();
      final raw = box?.get(_watchlistKey);
      if (raw == null || raw.isEmpty) return {};
      return Set<String>.from(jsonDecode(raw) as List);
    } catch (e, stackTrace) {
      AppLogger.error('Error reading watchlist', e, stackTrace);
      return {};
    }
  }

  Future<void> saveWatchlistPackages(Set<String> packages) async {
    try {
      final box = await _ensureMetaBoxOpen();
      await box?.put(_watchlistKey, jsonEncode(packages.toList()));
    } catch (e, stackTrace) {
      AppLogger.error('Error saving watchlist', e, stackTrace);
    }
  }

  // ── First-Launch Onboarding ────────────────────────────────────────

  Future<bool> hasCompletedOnboarding() async {
    try {
      final box = await _ensureMetaBoxOpen();
      return box?.get(_onboardingCompletedKey) == 'true';
    } catch (_) {
      return true;
    }
  }

  Future<void> markOnboardingCompleted() async {
    try {
      final box = await _ensureMetaBoxOpen();
      await box?.put(_onboardingCompletedKey, 'true');
    } catch (e, stackTrace) {
      AppLogger.error('Error saving onboarding completion', e, stackTrace);
    }
  }

  // ── Permission history ─────────────────────────────────────────────

  Future<void> savePermissionHistory(PermissionHistory history) async {
    try {
      final box = await _ensureHistoryBoxOpen();
      if (box == null) return;
      final key =
          '${history.packageName}_${history.scannedAt.toIso8601String()}';
      await box.put(key, jsonEncode(history.toJson()));
    } catch (e, stackTrace) {
      AppLogger.error('Error saving permission history', e, stackTrace);
    }
  }

  Future<List<PermissionHistory>> getPermissionHistory(
    String packageName,
  ) async {
    try {
      final box = await _ensureHistoryBoxOpen();
      if (box == null) return [];
      final histories = <PermissionHistory>[];
      final prefix = '${packageName}_';
      for (final key in box.keys) {
        if (key.toString().startsWith(prefix)) {
          final jsonStr = box.get(key);
          if (jsonStr != null) {
            try {
              histories.add(PermissionHistory.fromJson(jsonDecode(jsonStr)));
            } catch (_) {}
          }
        }
      }
      histories.sort((a, b) => b.scannedAt.compareTo(a.scannedAt));
      return histories.take(30).toList(); // Keep last 30 scans
    } catch (e, stackTrace) {
      AppLogger.error('Error reading permission history', e, stackTrace);
      return [];
    }
  }

  Future<void> savePermissionChangeEvents(
    List<PermissionChangeEvent> events,
  ) async {
    if (events.isEmpty) return;
    try {
      final box = await _ensurePermissionChangesBoxOpen();
      if (box == null) return;
      final batch = <String, String>{};
      for (var i = 0; i < events.length; i++) {
        final event = events[i];
        final key =
            '${event.packageName}_${event.detectedAt.millisecondsSinceEpoch}_$i';
        batch[key] = jsonEncode(event.toJson());
      }
      await box.putAll(batch);
      await _trimPermissionChangeEvents();
    } catch (e, stackTrace) {
      AppLogger.error('Error saving permission change events', e, stackTrace);
    }
  }

  Future<List<PermissionChangeEvent>> getPermissionChangeEvents({
    int limit = 50,
  }) async {
    try {
      final box = await _ensurePermissionChangesBoxOpen();
      if (box == null) return [];
      final events = <PermissionChangeEvent>[];
      for (final value in box.values) {
        try {
          events.add(PermissionChangeEvent.fromJson(jsonDecode(value)));
        } catch (_) {}
      }
      events.sort((a, b) => b.detectedAt.compareTo(a.detectedAt));
      return events.take(limit).toList();
    } catch (e, stackTrace) {
      AppLogger.error('Error reading permission change events', e, stackTrace);
      return [];
    }
  }

  Future<void> _trimPermissionChangeEvents() async {
    try {
      final box = await _ensurePermissionChangesBoxOpen();
      if (box == null || box.length < 500) return;

      final entries = <MapEntry<dynamic, DateTime>>[];
      for (final key in box.keys) {
        final raw = box.get(key);
        if (raw == null) continue;
        try {
          final decoded = jsonDecode(raw) as Map<String, dynamic>;
          final dt = DateTime.tryParse(decoded['detectedAt'] as String? ?? '');
          entries.add(MapEntry(key, dt ?? DateTime.fromMillisecondsSinceEpoch(0)));
        } catch (_) {
          entries.add(MapEntry(key, DateTime.fromMillisecondsSinceEpoch(0)));
        }
      }
      if (entries.length < 500) return;
      entries.sort((a, b) => b.value.compareTo(a.value));
      final keysToDelete = entries.skip(250).map((e) => e.key).toList();
      await box.deleteAll(keysToDelete);
    } catch (e, stackTrace) {
      AppLogger.error('Error trimming permission change events', e, stackTrace);
    }
  }

  Future<void> savePermissionJustification(
    PermissionJustification justification,
  ) async {
    try {
      final box = await _ensureJustificationBoxOpen();
      if (box == null) return;
      final key = '${justification.packageName}_${justification.permission}';
      await box.put(key, jsonEncode(justification.toJson()));
    } catch (e, stackTrace) {
      AppLogger.error('Error saving permission justification', e, stackTrace);
    }
  }

  Future<PermissionJustification?> getPermissionJustification(
    String packageName,
    String permission,
  ) async {
    try {
      final box = await _ensureJustificationBoxOpen();
      if (box == null) return null;
      final key = '${packageName}_$permission';
      final jsonStr = box.get(key);
      if (jsonStr != null) {
        return PermissionJustification.fromJson(jsonDecode(jsonStr));
      }
    } catch (e, stackTrace) {
      AppLogger.error('Error reading permission justification', e, stackTrace);
    }
    return null;
  }

  Future<List<PermissionJustification>> getAllJustifications(
    String packageName,
  ) async {
    try {
      final box = await _ensureJustificationBoxOpen();
      if (box == null) return [];
      final justifications = <PermissionJustification>[];
      final prefix = '${packageName}_';
      for (final key in box.keys) {
        if (key.toString().startsWith(prefix)) {
          final jsonStr = box.get(key);
          if (jsonStr != null) {
            try {
              justifications.add(
                PermissionJustification.fromJson(jsonDecode(jsonStr)),
              );
            } catch (_) {}
          }
        }
      }
      return justifications;
    } catch (e, stackTrace) {
      AppLogger.error('Error reading justifications', e, stackTrace);
      return [];
    }
  }

  Future<void> saveAppCapabilities(
    String packageName,
    List<String> capabilities,
  ) async {
    try {
      final box = await _ensureCapabilitiesBoxOpen();
      await box?.put(packageName, jsonEncode(capabilities));
    } catch (e, stackTrace) {
      AppLogger.error('Error saving app capabilities', e, stackTrace);
    }
  }

  Future<List<String>> getAppCapabilities(String packageName) async {
    try {
      final box = await _ensureCapabilitiesBoxOpen();
      final json = box?.get(packageName);
      if (json != null) {
        return List<String>.from(jsonDecode(json) as List);
      }
    } catch (e, stackTrace) {
      AppLogger.error('Error reading app capabilities', e, stackTrace);
    }
    return [];
  }

  Future<void> clearCache() async {
    try {
      final appsBox = await _ensureAppsBoxOpen();
      final metaBox = await _ensureMetaBoxOpen();
      await appsBox?.clear();
      await metaBox?.delete('apps_fingerprint');
    } catch (e, stackTrace) {
      AppLogger.error('Error clearing cache', e, stackTrace);
    }
  }

  Future<void> clearAllData() async {
    try {
      final appsBox = await _ensureAppsBoxOpen();
      final metaBox = await _ensureMetaBoxOpen();
      final historyBox = await _ensureHistoryBoxOpen();
      final justificationBox = await _ensureJustificationBoxOpen();
      final capabilitiesBox = await _ensureCapabilitiesBoxOpen();
      final changesBox = await _ensurePermissionChangesBoxOpen();

      await Future.wait([
        if (appsBox != null) appsBox.clear(),
        if (metaBox != null) metaBox.clear(),
        if (historyBox != null) historyBox.clear(),
        if (justificationBox != null) justificationBox.clear(),
        if (capabilitiesBox != null) capabilitiesBox.clear(),
        if (changesBox != null) changesBox.clear(),
      ]);
    } catch (e, stackTrace) {
      AppLogger.error('Error clearing all data', e, stackTrace);
    }
  }
}

Map<String, String> _encodeAppsForCache(List<AppInfo> apps) {
  final batch = <String, String>{};
  for (int i = 0; i < apps.length; i++) {
    batch['app_$i'] = jsonEncode(apps[i].toJson());
  }
  return batch;
}

List<AppInfo> _decodeCachedApps(List<String> values) {
  final apps = <AppInfo>[];
  for (final value in values) {
    try {
      apps.add(AppInfo.fromJson(jsonDecode(value)));
    } catch (_) {
      // Corrupt entries are ignored; the next scan refreshes the cache.
    }
  }
  return apps;
}
