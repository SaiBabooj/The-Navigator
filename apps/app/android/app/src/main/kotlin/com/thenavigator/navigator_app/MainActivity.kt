package com.thenavigator.navigator_app

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var pendingResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "thenavigator/system")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "permissionStatus" -> {
                        val permission = permissionFor(call.argument<String>("permission"))
                        if (permission == null) {
                            result.error("bad_permission", "Unknown permission", null)
                        } else {
                            result.success(statusFor(permission))
                        }
                    }
                    "requestPermission" -> {
                        val permission = permissionFor(call.argument<String>("permission"))
                        if (permission == null) {
                            result.error("bad_permission", "Unknown permission", null)
                        } else if (statusFor(permission) == "granted") {
                            result.success("granted")
                        } else if (pendingResult != null) {
                            result.error("busy", "A permission request is already in flight", null)
                        } else {
                            pendingResult = result
                            requestPermissions(arrayOf(permission), REQUEST_CODE)
                        }
                    }
                    "openAppSettings" -> {
                        val intent = Intent(
                            Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                            Uri.parse("package:$packageName"),
                        ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        startActivity(intent)
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != REQUEST_CODE) return
        val granted = grantResults.isNotEmpty() &&
            grantResults[0] == PackageManager.PERMISSION_GRANTED
        pendingResult?.success(if (granted) "granted" else "denied")
        pendingResult = null
    }

    private fun permissionFor(name: String?): String? = when (name) {
        "location" -> Manifest.permission.ACCESS_FINE_LOCATION
        "camera" -> Manifest.permission.CAMERA
        else -> null
    }

    private fun statusFor(permission: String): String =
        if (checkSelfPermission(permission) == PackageManager.PERMISSION_GRANTED) {
            "granted"
        } else {
            "denied"
        }

    companion object {
        private const val REQUEST_CODE = 4201
    }
}
