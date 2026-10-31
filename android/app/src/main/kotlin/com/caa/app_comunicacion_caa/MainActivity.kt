package com.caa.app_comunicacion_caa

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import android.app.ActivityManager
import android.app.KeyguardManager
import android.app.admin.DevicePolicyManager
import android.content.ComponentName
import android.content.Context
import android.os.Build

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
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
