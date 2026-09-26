package com.example.e_akshar

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import android.util.Log
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.IOException

class MainActivity: FlutterFragmentActivity() {
	private val updateChannel = "com.example.e_akshar/update"
	private val tag = "eAksharUpdate"

	override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
		super.configureFlutterEngine(flutterEngine)
		Log.d(tag, "configureFlutterEngine: registering update channel")

		MethodChannel(flutterEngine.dartExecutor.binaryMessenger, updateChannel)
			.setMethodCallHandler { call, result ->
				Log.d(tag, "Method call received: ${call.method}")
				when (call.method) {
					"installApk" -> {
						val path = call.argument<String>("path")
						if (path.isNullOrBlank()) {
							result.error("INVALID_PATH", "APK path is missing", null)
							return@setMethodCallHandler
						}

						try {
							val installed = installApk(path)
							result.success(installed)
						} catch (e: Exception) {
							Log.e(tag, "INSTALL_ERROR: ${e.localizedMessage}", e)
							result.error("INSTALL_ERROR", e.localizedMessage, null)
						}
					}
					else -> result.notImplemented()
				}
			}
	}

	private fun installApk(path: String): Boolean {
		val sourceFile = File(path)
		require(sourceFile.exists()) { "APK not found at $path" }

		// Check Android 8.0+ Unknown App Sources Permission
		if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
			if (!packageManager.canRequestPackageInstalls()) {
				Log.w(tag, "REQUEST_INSTALL_PACKAGES permission not granted. Prompting user settings.")
				val manageIntent = Intent(
					Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
					Uri.parse("package:$packageName")
				).apply {
					addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
				}
				startActivity(manageIntent)
				return false
			}
		}

		// Ensure target directory in cache exists
		val updateDir = File(cacheDir, "updates")
		if (!updateDir.exists()) {
			updateDir.mkdirs()
		}

		val apkFile = File(updateDir, "update.apk")
		try {
			sourceFile.copyTo(apkFile, overwrite = true)
		} catch (e: IOException) {
			throw IllegalStateException("Failed to copy APK to cache: ${e.localizedMessage}")
		}
		Log.d(tag, "installApk: opening package installer for ${apkFile.absolutePath}")

		val apkUri = FileProvider.getUriForFile(
			this,
			"${packageName}.provider",
			apkFile
		)

		val intent = Intent(Intent.ACTION_VIEW).apply {
			setDataAndType(apkUri, "application/vnd.android.package-archive")
			addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
			addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
		}

		startActivity(intent)
		return true
	}
}

