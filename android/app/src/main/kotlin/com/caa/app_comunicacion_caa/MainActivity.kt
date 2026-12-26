package com.caa.app_comunicacion_caa

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import android.app.ActivityManager
import android.app.KeyguardManager
import android.app.admin.DevicePolicyManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build

class MainActivity : FlutterActivity() {
    private var voiceCapture: VoiceLabCapture? = null
    private var backupTransfer: BackupTransfer? = null
    private var familyVoice: FamilyVoiceRecorder? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        voiceCapture = VoiceLabCapture(this)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "tuki_tuki/voice_lab")
            .setMethodCallHandler { call, result -> voiceCapture!!.handle(call, result) }
        backupTransfer = BackupTransfer(this)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "tuki_tuki/backup")
            .setMethodCallHandler { call, result -> backupTransfer!!.handle(call, result) }
        familyVoice = FamilyVoiceRecorder(this)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "tuki_tuki/family_voice")
            .setMethodCallHandler { call, result -> familyVoice!!.handle(call, result) }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "tuki_tuki/board_lock")
            .setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "status" -> result.success(lockStatus())
                        "start" -> {
                            val keyguard = getSystemService(Context.KEYGUARD_SERVICE) as KeyguardManager
                            if (keyguard.isKeyguardLocked) {
                                result.error("DEVICE_LOCKED", "Desbloquea el dispositivo antes de fijar el tablero", null)
                            } else {
                                val dpm = getSystemService(Context.DEVICE_POLICY_SERVICE) as DevicePolicyManager
                                // Solo configurar políticas cuando este paquete ya fue
                                // aprovisionado explícitamente como propietario del dispositivo.
                                if (dpm.isDeviceOwnerApp(packageName)) {
                                    val admin = ComponentName(this, CommunicatorDeviceAdminReceiver::class.java)
                                    dpm.setLockTaskPackages(admin, arrayOf(packageName))
                                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                                        dpm.setLockTaskFeatures(admin, DevicePolicyManager.LOCK_TASK_FEATURE_NONE)
                                    }
                                }
                                if (lockMode() == ActivityManager.LOCK_TASK_MODE_NONE) startLockTask()
                                result.success(null)
                            }
                        }
                        "stop" -> {
                            if (lockMode() != ActivityManager.LOCK_TASK_MODE_NONE) stopLockTask()
                            result.success(null)
                        }
                        else -> result.notImplemented()
                    }
                } catch (error: Exception) {
                    result.error("BOARD_LOCK_ERROR", error.message, null)
                }
            }
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        val granted = grantResults.isNotEmpty() && grantResults[0] == android.content.pm.PackageManager.PERMISSION_GRANTED
        if (requestCode == VoiceLabCapture.PERMISSION_REQUEST) voiceCapture?.permissionResult(granted)
        if (requestCode == FamilyVoiceRecorder.PERMISSION_REQUEST) familyVoice?.permissionResult(granted)
    }

    override fun onPause() { voiceCapture?.stop(true); familyVoice?.interrupt(); super.onPause() }
    override fun onDestroy() { voiceCapture?.dispose(); backupTransfer?.dispose(); familyVoice?.dispose(); super.onDestroy() }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == VoiceLabCapture.EXPORT_REQUEST) {
            voiceCapture?.exportResult(resultCode, data)
        }
        if (requestCode == BackupTransfer.EXPORT_REQUEST || requestCode == BackupTransfer.IMPORT_REQUEST) {
            backupTransfer?.result(requestCode, resultCode, data)
        }
    }

    private fun lockMode(): Int =
        (getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager).lockTaskModeState

    private fun lockStatus(): Map<String, Any> {
        val dpm = getSystemService(Context.DEVICE_POLICY_SERVICE) as DevicePolicyManager
        return mapOf(
            "mode" to when (lockMode()) {
                ActivityManager.LOCK_TASK_MODE_LOCKED -> "locked"
                ActivityManager.LOCK_TASK_MODE_PINNED -> "pinned"
                else -> "none"
            },
            "canLockFully" to (dpm.isDeviceOwnerApp(packageName) || dpm.isLockTaskPermitted(packageName))
        )
    }
}
