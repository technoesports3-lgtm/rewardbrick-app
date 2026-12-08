package com.example.rewardbrick_app

import android.app.AppOpsManager
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Debug
import android.os.Process
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.security.MessageDigest

/**
 * Reward Brick hard security gate.
 *
 * Exposes a single platform channel ("rewardbrick/security") that lets Dart:
 *  - read the device security posture (developer options, USB debugging, mock
 *    location provider, emulator, root, attached debugger),
 *  - derive a stable, privacy-safe device identity for account binding,
 *  - deep-link the user into the exact Android settings screen to fix it,
 *  - optionally enable FLAG_SECURE to block screenshots.
 */
class MainActivity : FlutterActivity() {

    private val channelName = "rewardbrick/security"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "getDeviceSecurityStatus" -> result.success(securityStatus())
                        "getDeviceIdentity" -> result.success(deviceIdentity())
                        "openDeveloperOptions" -> result.success(openDeveloperOptions())
                        "openApplicationSettings" -> result.success(openApplicationSettings())
                        "openLocationSettings" -> result.success(openLocationSettings())
                        "setSecureScreen" -> {
                            val enabled = call.argument<Boolean>("enabled") ?: false
                            setSecureScreen(enabled)
                            result.success(true)
                        }
                        else -> result.notImplemented()
                    }
                } catch (error: Exception) {
                    result.error("SECURITY_CHANNEL_ERROR", error.message, null)
                }
            }
    }

    // ---------------------------------------------------------------------
    // Security posture
    // ---------------------------------------------------------------------

    private fun securityStatus(): Map<String, Any> {
        val developerOptions = isDeveloperOptionsEnabled()
        // USB debugging can only be toggled from developer options, but check
        // the dedicated global flag as well (it survives some OEM quirks).
        val usbDebugging = isAdbEnabled()

        return mapOf(
            "developerOptions" to developerOptions,
            "usbDebugging" to usbDebugging,
            "mockLocation" to isMockLocationEnabled(),
            "emulator" to isEmulator(),
            "rooted" to isRooted(),
            "debuggerAttached" to Debug.isDebuggerConnected(),
            "sdkInt" to Build.VERSION.SDK_INT,
            "androidVersion" to Build.VERSION.RELEASE,
            "checkedAt" to System.currentTimeMillis()
        )
    }

    private fun isDeveloperOptionsEnabled(): Boolean {
        return Settings.Global.getInt(
            contentResolver,
            Settings.Global.DEVELOPMENT_SETTINGS_ENABLED,
            0
        ) == 1
    }

    private fun isAdbEnabled(): Boolean {
        return Settings.Global.getInt(
            contentResolver,
            Settings.Global.ADB_ENABLED,
            0
        ) == 1
    }

    private fun isMockLocationEnabled(): Boolean {
        // Legacy global flag (pre-API 23 and some OEM builds).
        val legacy = try {
            Settings.Secure.getString(contentResolver, Settings.Secure.ALLOW_MOCK_LOCATION)
        } catch (_: Exception) {
            null
        }
        if (legacy == "1") return true

        // Modern per-app op check.
        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                val appOps = getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
                val mode = appOps.checkOpNoThrow(
                    AppOpsManager.OPSTR_MOCK_LOCATION,
                    Process.myUid(),
                    packageName
                )
                mode == AppOpsManager.MODE_ALLOWED
            } else {
                false
            }
        } catch (_: Exception) {
            false
        }
    }

    private fun isEmulator(): Boolean {
        val fingerprint = Build.FINGERPRINT.lowercase()
        val model = Build.MODEL.lowercase()
        val product = Build.PRODUCT.lowercase()
        val hardware = Build.HARDWARE.lowercase()
        return fingerprint.startsWith("generic") ||
            fingerprint.contains("emulator") ||
            fingerprint.contains("vbox") ||
            model.contains("google_sdk") ||
            model.contains("emulator") ||
            model.contains("android sdk built for") ||
            product.contains("sdk") ||
            product.contains("emulator") ||
            product.contains("simulator") ||
            hardware.contains("goldfish") ||
            hardware.contains("ranchu") ||
            Build.TAGS?.contains("test-keys") == true
    }

    private fun isRooted(): Boolean {
        val suPaths = arrayOf(
            "/system/app/Superuser.apk",
            "/sbin/su",
            "/system/bin/su",
            "/system/xbin/su",
            "/data/local/xbin/su",
            "/data/local/bin/su",
            "/system/sd/xbin/su",
            "/system/bin/failsafe/su",
            "/data/local/su",
            "/su/bin/su",
            "/system/xbin/daemonsu"
        )
        return try {
            suPaths.any { File(it).exists() } ||
                Build.TAGS?.contains("test-keys") == true
        } catch (_: Exception) {
            false
        }
    }

    // ---------------------------------------------------------------------
    // Device identity (stable, non-reversible, per-install + per-package)
    // ---------------------------------------------------------------------

    private fun deviceIdentity(): Map<String, Any> {
        val androidId = try {
            Settings.Secure.getString(contentResolver, Settings.Secure.ANDROID_ID) ?: ""
        } catch (_: Exception) {
            ""
        }

        val raw = listOf(
            androidId,
            packageName,
            Build.FINGERPRINT,
            Build.MANUFACTURER,
            Build.MODEL,
            Build.BOARD
        ).joinToString("|")

        val digest = MessageDigest.getInstance("SHA-256")
            .digest(raw.toByteArray(Charsets.UTF_8))
            .joinToString("") { "%02x".format(it) }

        return mapOf(
            "deviceId" to digest,
            "model" to "${Build.MANUFACTURER} ${Build.MODEL}".trim(),
            "manufacturer" to Build.MANUFACTURER,
            "brand" to Build.BRAND,
            "osVersion" to Build.VERSION.RELEASE,
            "sdkInt" to Build.VERSION.SDK_INT,
            "platform" to "android",
            "isPhysicalDevice" to !isEmulator()
        )
    }

    // ---------------------------------------------------------------------
    // Settings deep links
    // ---------------------------------------------------------------------

    private fun openDeveloperOptions(): Boolean {
        val intents = listOf(
            Intent(Settings.ACTION_APPLICATION_DEVELOPMENT_SETTINGS),
            Intent(Settings.ACTION_DEVICE_INFO_SETTINGS),
            Intent(Settings.ACTION_SETTINGS)
        )
        return launchFirstAvailable(intents)
    }

    private fun openApplicationSettings(): Boolean {
        val intent = Intent(
            Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
            Uri.fromParts("package", packageName, null)
        )
        return launchFirstAvailable(listOf(intent, Intent(Settings.ACTION_SETTINGS)))
    }

    private fun openLocationSettings(): Boolean {
        return launchFirstAvailable(
            listOf(
                Intent(Settings.ACTION_LOCATION_SOURCE_SETTINGS),
                Intent(Settings.ACTION_SETTINGS)
            )
        )
    }

    private fun launchFirstAvailable(intents: List<Intent>): Boolean {
        for (intent in intents) {
            try {
                intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                startActivity(intent)
                return true
            } catch (_: Exception) {
                // try the next fallback
            }
        }
        return false
    }

    // ---------------------------------------------------------------------
    // Screenshot / screen-record protection
    // ---------------------------------------------------------------------

    private fun setSecureScreen(enabled: Boolean) {
        runOnUiThread {
            if (enabled) {
                window.setFlags(
                    android.view.WindowManager.LayoutParams.FLAG_SECURE,
                    android.view.WindowManager.LayoutParams.FLAG_SECURE
                )
            } else {
                window.clearFlags(android.view.WindowManager.LayoutParams.FLAG_SECURE)
            }
        }
    }
}
