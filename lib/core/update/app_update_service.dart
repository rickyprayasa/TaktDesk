import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What Google Play says about an update for this install (android/.../AppUpdateBridge.kt).
class AppUpdateInfo {
  /// "available", "none", "inProgress", "unknown", or "unsupported" (not installed from Play, no Play services, off
  /// Android).
  final String availability;
  final int versionCode;
  final bool flexibleAllowed;
  final bool immediateAllowed;

  /// 0-5, set per release in the Play Console; 4-5 = critical.
  final int priority;
  final int? stalenessDays;
  final String installStatus;
  final int downloaded;
  final int total;

  const AppUpdateInfo({
    required this.availability,
    this.versionCode = 0,
    this.flexibleAllowed = false,
    this.immediateAllowed = false,
    this.priority = 0,
    this.stalenessDays,
    this.installStatus = 'unknown',
    this.downloaded = 0,
    this.total = 0,
  });

  static const unsupported = AppUpdateInfo(availability: 'unsupported');

  factory AppUpdateInfo.fromMap(Map<dynamic, dynamic> m) => AppUpdateInfo(
        availability: m['availability'] as String? ?? 'unknown',
        versionCode: (m['versionCode'] as num?)?.toInt() ?? 0,
        flexibleAllowed: m['flexibleAllowed'] == true,
        immediateAllowed: m['immediateAllowed'] == true,
        priority: (m['priority'] as num?)?.toInt() ?? 0,
        stalenessDays: (m['stalenessDays'] as num?)?.toInt(),
        installStatus: m['installStatus'] as String? ?? 'unknown',
        downloaded: (m['downloaded'] as num?)?.toInt() ?? 0,
        total: (m['total'] as num?)?.toInt() ?? 0,
      );
}

/// A flexible download's progress, pushed by Play while it runs.
class InstallProgress {
  final String status; // pending, downloading, downloaded, installing, installed, failed, canceled, unknown
  final int downloaded;
  final int total;

  const InstallProgress(this.status, this.downloaded, this.total);

  double get fraction => total > 0 ? (downloaded / total).clamp(0.0, 1.0) : 0.0;
}

final appUpdateServiceProvider = Provider<AppUpdateService>((ref) {
  final service = AppUpdateService();
  ref.onDispose(service.dispose);
  return service;
});

/// Google Play in-app updates over the com.zykl.app/update channel. Every call degrades to "unsupported" when the
/// native side is missing (tests, a sideloaded build, no Play services), so callers never have to guard.
class AppUpdateService {
  static const MethodChannel channel = MethodChannel('com.zykl.app/update');

  final _progress = StreamController<InstallProgress>.broadcast();
  final _resume = StreamController<AppUpdateInfo>.broadcast();
  final _flow = StreamController<String>.broadcast();

  AppUpdateService() {
    channel.setMethodCallHandler((call) async {
      final args = call.arguments;
      switch (call.method) {
        case 'onInstallState':
          final m = args as Map;
          _progress.add(InstallProgress(
            m['status'] as String? ?? 'unknown',
            (m['downloaded'] as num?)?.toInt() ?? 0,
            (m['total'] as num?)?.toInt() ?? 0,
          ));
        case 'onResumeInfo':
          _resume.add(AppUpdateInfo.fromMap(args as Map));
        case 'onFlowResult':
          _flow.add(args as String? ?? 'unknown');
      }
      return null;
    });
  }

  Stream<InstallProgress> get progress => _progress.stream;

  /// Play's state each time ZYKL comes back to the screen (e.g. a download that finished meanwhile).
  Stream<AppUpdateInfo> get onResume => _resume.stream;

  /// What the user did on Play's own update screen: accepted, cancelled, failed.
  Stream<String> get flowResults => _flow.stream;

  Future<AppUpdateInfo> check() async {
    try {
      final m = await channel.invokeMethod<Map<dynamic, dynamic>>('check');
      return m == null ? AppUpdateInfo.unsupported : AppUpdateInfo.fromMap(m);
    } catch (_) {
      return AppUpdateInfo.unsupported;
    }
  }

  /// Opens Play's update flow: flexible (download while ZYKL is used) or immediate (Play's full-screen update).
  Future<bool> start({required bool immediate}) async {
    try {
      return await channel.invokeMethod<bool>('start', {'immediate': immediate}) ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Installs a downloaded flexible update; the app restarts.
  Future<void> complete() async {
    try {
      await channel.invokeMethod<bool>('complete');
    } catch (_) {}
  }

  void dispose() {
    channel.setMethodCallHandler(null);
    _progress.close();
    _resume.close();
    _flow.close();
  }
}
