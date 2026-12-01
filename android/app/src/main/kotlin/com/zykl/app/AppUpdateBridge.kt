package com.zykl.app

import android.app.Activity
import com.google.android.play.core.appupdate.AppUpdateInfo
import com.google.android.play.core.appupdate.AppUpdateManager
import com.google.android.play.core.appupdate.AppUpdateManagerFactory
import com.google.android.play.core.appupdate.AppUpdateOptions
import com.google.android.play.core.install.InstallStateUpdatedListener
import com.google.android.play.core.install.model.ActivityResult
import com.google.android.play.core.install.model.AppUpdateType
import com.google.android.play.core.install.model.InstallStatus
import com.google.android.play.core.install.model.UpdateAvailability
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/**
 * Google Play in-app updates for lib/core/update/. The Play Store app on the phone does the checking and the download
 * (over the phone's connection); ZYKL itself still has no server. Only a build installed from Google Play can update
 * this way: a sideloaded APK (the devpro build) reports "unsupported" and the Dart side stays quiet.
 */
class AppUpdateBridge(private val activity: Activity, messenger: BinaryMessenger) {
    companion object {
        const val CHANNEL = "com.zykl.app/update"
        const val REQUEST_UPDATE = 3201
    }

    private val channel = MethodChannel(messenger, CHANNEL)
    private val manager: AppUpdateManager = AppUpdateManagerFactory.create(activity)
    private var lastInfo: AppUpdateInfo? = null

    /** An immediate (full-screen) update was started: if the user leaves Play's screen, it is resumed on return. */
    private var immediateStarted = false

    private val listener = InstallStateUpdatedListener { state ->
        channel.invokeMethod(
            "onInstallState",
            mapOf(
                "status" to statusName(state.installStatus()),
                "downloaded" to state.bytesDownloaded(),
                "total" to state.totalBytesToDownload(),
            ),
        )
    }

    init {
        manager.registerListener(listener)
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "check" -> manager.appUpdateInfo
                    .addOnSuccessListener { info ->
                        lastInfo = info
                        result.success(describe(info))
                    }
                    .addOnFailureListener { result.success(mapOf("availability" to "unsupported")) }
                "start" -> {
                    val immediate = call.argument<Boolean>("immediate") == true
                    val type = if (immediate) AppUpdateType.IMMEDIATE else AppUpdateType.FLEXIBLE
                    val info = lastInfo
                    if (info == null || !info.isUpdateTypeAllowed(type)) {
                        result.success(false)
                    } else {
                        val started = try {
                            manager.startUpdateFlowForResult(
                                info, activity, AppUpdateOptions.newBuilder(type).build(), REQUEST_UPDATE,
                            )
                        } catch (_: Exception) {
                            false
                        }
                        if (started && immediate) immediateStarted = true
                        result.success(started)
                    }
                }
                "complete" -> {
                    manager.completeUpdate()
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
    }

    /** From MainActivity.onResume: a download that finished while ZYKL was away, or an immediate update to resume. */
    fun onResume() {
        manager.appUpdateInfo.addOnSuccessListener { info ->
            lastInfo = info
            channel.invokeMethod("onResumeInfo", describe(info))
            if (immediateStarted &&
                info.updateAvailability() == UpdateAvailability.DEVELOPER_TRIGGERED_UPDATE_IN_PROGRESS
            ) {
                try {
                    manager.startUpdateFlowForResult(
                        info, activity, AppUpdateOptions.newBuilder(AppUpdateType.IMMEDIATE).build(), REQUEST_UPDATE,
                    )
                } catch (_: Exception) {
                }
            }
        }
    }

    /** From MainActivity.onActivityResult for [REQUEST_UPDATE]: what the user did on Play's update screen. */
    fun onFlowResult(resultCode: Int) {
        val outcome = when (resultCode) {
            Activity.RESULT_OK -> "accepted"
            Activity.RESULT_CANCELED -> "cancelled"
            ActivityResult.RESULT_IN_APP_UPDATE_FAILED -> "failed"
            else -> "unknown"
        }
        if (outcome != "accepted") immediateStarted = false
        channel.invokeMethod("onFlowResult", outcome)
    }

    fun dispose() {
        manager.unregisterListener(listener)
        channel.setMethodCallHandler(null)
    }

    private fun describe(info: AppUpdateInfo): Map<String, Any?> = mapOf(
        "availability" to when (info.updateAvailability()) {
            UpdateAvailability.UPDATE_AVAILABLE -> "available"
            UpdateAvailability.UPDATE_NOT_AVAILABLE -> "none"
            UpdateAvailability.DEVELOPER_TRIGGERED_UPDATE_IN_PROGRESS -> "inProgress"
            else -> "unknown"
        },
        "versionCode" to info.availableVersionCode(),
        "flexibleAllowed" to info.isUpdateTypeAllowed(AppUpdateType.FLEXIBLE),
        "immediateAllowed" to info.isUpdateTypeAllowed(AppUpdateType.IMMEDIATE),
        "priority" to info.updatePriority(),
        "stalenessDays" to info.clientVersionStalenessDays(),
        "installStatus" to statusName(info.installStatus()),
        "downloaded" to info.bytesDownloaded(),
        "total" to info.totalBytesToDownload(),
    )

    private fun statusName(status: Int): String = when (status) {
        InstallStatus.PENDING -> "pending"
        InstallStatus.DOWNLOADING -> "downloading"
        InstallStatus.DOWNLOADED -> "downloaded"
        InstallStatus.INSTALLING -> "installing"
        InstallStatus.INSTALLED -> "installed"
        InstallStatus.FAILED -> "failed"
        InstallStatus.CANCELED -> "canceled"
        else -> "unknown"
    }
}
