import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../focus/focus_lock_controller.dart';
import '../../features/timer/presentation/chrono_dial_controller.dart';
import 'app_update_service.dart';

enum UpdatePhase { unknown, upToDate, available, downloading, downloaded, installing, failed, unsupported }

class AppUpdateState {
  final UpdatePhase phase;
  final int versionCode;

  /// 0..1 while downloading.
  final double progress;

  /// LATER was pressed: the notice stays away until something new happens (the download finishing, the next start).
  final bool dismissed;

  const AppUpdateState({
    this.phase = UpdatePhase.unknown,
    this.versionCode = 0,
    this.progress = 0,
    this.dismissed = false,
  });

  /// Whether the desk's update notice has anything to say.
  bool get hasNotice =>
      !dismissed &&
      (phase == UpdatePhase.available ||
          phase == UpdatePhase.downloading ||
          phase == UpdatePhase.downloaded ||
          phase == UpdatePhase.failed);

  AppUpdateState copyWith({UpdatePhase? phase, int? versionCode, double? progress, bool? dismissed}) => AppUpdateState(
        phase: phase ?? this.phase,
        versionCode: versionCode ?? this.versionCode,
        progress: progress ?? this.progress,
        dismissed: dismissed ?? this.dismissed,
      );
}

final appUpdateProvider = StateNotifierProvider<AppUpdateController, AppUpdateState>((ref) {
  return AppUpdateController(
    ref.watch(appUpdateServiceProvider),
    busy: () => ref.read(chronoDialProvider).isRunning || ref.read(focusLockProvider).isLocked,
  );
});

/// Google Play in-app updates, quietly: checked when the desk opens (Play does the network part), offered on a small
/// notice on the desk, downloaded in the background while ZYKL stays usable, installed with one RESTART. A release
/// marked critical in the Play Console (priority 4-5) opens Play's full-screen update instead, but never in the
/// middle of a focus session or a lockdown.
class AppUpdateController extends StateNotifier<AppUpdateState> {
  final AppUpdateService _service;
  final bool Function() _busy;
  final List<StreamSubscription<dynamic>> _subs = [];
  AppUpdateInfo? _info;
  bool _checking = false;

  AppUpdateController(this._service, {bool Function()? busy})
      : _busy = busy ?? (() => false),
        super(const AppUpdateState()) {
    _subs
      ..add(_service.progress.listen(_onProgress))
      ..add(_service.onResume.listen((info) => _apply(info, allowImmediate: false)))
      ..add(_service.flowResults.listen(_onFlowResult));
  }

  /// [manual] from Settings' CHECK key: never jumps into a full-screen update on its own.
  Future<void> check({bool manual = false}) async {
    if (_checking) return;
    _checking = true;
    try {
      final info = await _service.check();
      if (!mounted) return;
      _apply(info, allowImmediate: !manual);
      if (manual && state.dismissed) state = state.copyWith(dismissed: false);
    } finally {
      _checking = false;
    }
  }

  void _apply(AppUpdateInfo info, {required bool allowImmediate}) {
    _info = info;
    switch (info.installStatus) {
      case 'downloaded':
        state = state.copyWith(phase: UpdatePhase.downloaded, versionCode: info.versionCode, dismissed: false);
        return;
      case 'downloading':
      case 'pending':
        state = state.copyWith(
          phase: UpdatePhase.downloading,
          versionCode: info.versionCode,
          progress: info.total > 0 ? info.downloaded / info.total : state.progress,
        );
        return;
    }
    switch (info.availability) {
      case 'unsupported':
        state = state.copyWith(phase: UpdatePhase.unsupported);
      case 'none':
        state = state.copyWith(phase: UpdatePhase.upToDate);
      case 'available':
        if (state.phase == UpdatePhase.downloading || state.phase == UpdatePhase.installing) return;
        state = state.copyWith(phase: UpdatePhase.available, versionCode: info.versionCode);
        if (allowImmediate && info.priority >= 4 && info.immediateAllowed && !_busy()) {
          _service.start(immediate: true);
        }
      default:
        break;
    }
  }

  /// UPDATE on the notice: the flexible download (or Play's full screen if that's the only way Play allows).
  Future<void> update() async {
    final info = _info;
    final immediate = info != null && !info.flexibleAllowed && info.immediateAllowed;
    state = state.copyWith(phase: UpdatePhase.downloading, progress: 0, dismissed: false);
    final started = await _service.start(immediate: immediate);
    if (!started && mounted) state = state.copyWith(phase: UpdatePhase.failed);
  }

  /// RESTART on the notice: install the downloaded update (Play restarts the app).
  Future<void> restart() async {
    state = state.copyWith(phase: UpdatePhase.installing);
    await _service.complete();
  }

  /// LATER on the notice.
  void later() => state = state.copyWith(dismissed: true);

  void _onProgress(InstallProgress p) {
    switch (p.status) {
      case 'pending':
      case 'downloading':
        state = state.copyWith(phase: UpdatePhase.downloading, progress: p.fraction);
      case 'downloaded':
        state = state.copyWith(phase: UpdatePhase.downloaded, progress: 1, dismissed: false);
      case 'installing':
        state = state.copyWith(phase: UpdatePhase.installing);
      case 'failed':
        state = state.copyWith(phase: UpdatePhase.failed);
      case 'canceled':
        state = state.copyWith(phase: UpdatePhase.available, progress: 0);
    }
  }

  void _onFlowResult(String outcome) {
    // Backing out of Play's sheet before anything downloaded: the offer stands.
    if (outcome == 'cancelled' && state.phase == UpdatePhase.downloading && state.progress == 0) {
      state = state.copyWith(phase: UpdatePhase.available);
    } else if (outcome == 'failed') {
      state = state.copyWith(phase: UpdatePhase.failed);
    }
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    super.dispose();
  }
}
