package com.thenavigator.navigator_app

import android.Manifest
import android.app.DownloadManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var pendingResult: MethodChannel.Result? = null
    private var systemChannel: MethodChannel? = null
    private var pendingUpdateUrl: String? = null
    private var pendingInstallUri: Uri? = null
    private var lastDownloadId: Long = -1L
    private var receiverRegistered = false

    private val downloadReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            if (intent.action != DownloadManager.ACTION_DOWNLOAD_COMPLETE) return
            val id = intent.getLongExtra(DownloadManager.EXTRA_DOWNLOAD_ID, -1L)
            if (id == -1L || id != lastDownloadId) return
            lastDownloadId = -1L
            val manager = getSystemService(Context.DOWNLOAD_SERVICE) as DownloadManager
            var apkUri: Uri? = null
            val cursor = manager.query(DownloadManager.Query().setFilterById(id))
            try {
                if (cursor.moveToFirst()) {
                    val statusColumn = cursor.getColumnIndex(DownloadManager.COLUMN_STATUS)
                    if (statusColumn >= 0 &&
                        cursor.getInt(statusColumn) == DownloadManager.STATUS_SUCCESSFUL
                    ) {
                        apkUri = manager.getUriForDownloadedFile(id)
                    }
                }
            } finally {
                cursor.close()
            }
            val uri = apkUri
            if (uri == null) {
                systemChannel?.invokeMethod("updateFailed", null)
            } else if (canRequestPackageInstalls()) {
                launchInstaller(uri)
            } else {
                pendingInstallUri = uri
                openInstallPermissionSettings()
            }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val channel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "thenavigator/system",
        )
        systemChannel = channel
        channel.setMethodCallHandler { call, result ->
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
                "installUpdate" -> {
                    val url = call.argument<String>("url")
                    if (url.isNullOrBlank() || !url.startsWith("https://")) {
                        result.error("bad_url", "Update URL must use https", null)
                    } else {
                        result.success(startUpdate(url))
                    }
                }
                else -> result.notImplemented()
            }
        }
        registerDownloadReceiver()
    }

    override fun onResume() {
        super.onResume()
        val installUri = pendingInstallUri
        if (installUri != null && canRequestPackageInstalls()) {
            pendingInstallUri = null
            launchInstaller(installUri)
            return
        }
        val updateUrl = pendingUpdateUrl
        if (updateUrl != null && canRequestPackageInstalls()) {
            pendingUpdateUrl = null
            if (enqueueUpdateDownload(updateUrl) != "started") {
                systemChannel?.invokeMethod("updateFailed", null)
            }
        }
    }

    override fun onDestroy() {
        if (receiverRegistered) {
            unregisterReceiver(downloadReceiver)
            receiverRegistered = false
        }
        systemChannel = null
        super.onDestroy()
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

    private fun registerDownloadReceiver() {
        if (receiverRegistered) return
        val filter = IntentFilter(DownloadManager.ACTION_DOWNLOAD_COMPLETE)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            registerReceiver(downloadReceiver, filter, Context.RECEIVER_EXPORTED)
        } else {
            registerReceiver(downloadReceiver, filter)
        }
        receiverRegistered = true
    }

    private fun startUpdate(url: String): String {
        if (!canRequestPackageInstalls()) {
            pendingUpdateUrl = url
            openInstallPermissionSettings()
            return "needs_permission"
        }
        return enqueueUpdateDownload(url)
    }

    private fun canRequestPackageInstalls(): Boolean =
        Build.VERSION.SDK_INT < Build.VERSION_CODES.O ||
            packageManager.canRequestPackageInstalls()

    private fun openInstallPermissionSettings() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val intent = Intent(
            Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
            Uri.parse("package:$packageName"),
        ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        try {
            startActivity(intent)
        } catch (_: Exception) {
            // No such settings screen — the installer prompt will ask instead.
        }
    }

    private fun enqueueUpdateDownload(url: String): String = try {
        val fileName = "thenavigator-update-${System.currentTimeMillis()}.apk"
        val request = DownloadManager.Request(Uri.parse(url))
            .setTitle("The Navigator update")
            .setMimeType("application/vnd.android.package-archive")
            .setNotificationVisibility(
                DownloadManager.Request.VISIBILITY_VISIBLE_NOTIFY_COMPLETED,
            )
            .setDestinationInExternalFilesDir(
                this,
                Environment.DIRECTORY_DOWNLOADS,
                fileName,
            )
        val manager = getSystemService(Context.DOWNLOAD_SERVICE) as DownloadManager
        lastDownloadId = manager.enqueue(request)
        "started"
    } catch (_: Exception) {
        "failed"
    }

    private fun launchInstaller(uri: Uri) {
        val intent = Intent(Intent.ACTION_VIEW)
            .setDataAndType(uri, "application/vnd.android.package-archive")
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_GRANT_READ_URI_PERMISSION)
        try {
            startActivity(intent)
        } catch (_: Exception) {
            systemChannel?.invokeMethod("updateFailed", null)
        }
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
