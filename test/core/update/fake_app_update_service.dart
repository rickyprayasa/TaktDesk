import 'dart:async';

import 'package:takt_desk/core/update/app_update_service.dart';

/// A scripted Google Play for the update tests.
class FakeAppUpdateService extends AppUpdateService {
  AppUpdateInfo next;
  final List<bool> started = [];
  int completed = 0;
  bool startResult = true;
  final progressCtl = StreamController<InstallProgress>.broadcast();
  final resumeCtl = StreamController<AppUpdateInfo>.broadcast();
  final flowCtl = StreamController<String>.broadcast();

  FakeAppUpdateService(this.next);

  @override
  Stream<InstallProgress> get progress => progressCtl.stream;
  @override
  Stream<AppUpdateInfo> get onResume => resumeCtl.stream;
  @override
  Stream<String> get flowResults => flowCtl.stream;

  @override
  Future<AppUpdateInfo> check() async => next;

  @override
  Future<bool> start({required bool immediate}) async {
    started.add(immediate);
    return startResult;
  }

  @override
  Future<void> complete() async => completed++;
}

const flexibleUpdate = AppUpdateInfo(
  availability: 'available',
  versionCode: 13,
  flexibleAllowed: true,
  immediateAllowed: true,
  installStatus: 'unknown',
);
