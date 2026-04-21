package com.example.e_akshar

import android.content.Intent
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
							installApk(path)
							result.success(true)
						} catch (e: Exception) {
							result.error("INSTALL_ERROR", e.localizedMessage, null)
						}
					}
					else -> result.notImplemented()
				}
			}
	}

	private fun installApk(path: String) {
		val sourceFile = File(path)
		require(sourceFile.exists()) { "APK not found at $path" }

		// FileProvider is configured for cache/files roots; app_flutter may not be in provider paths.
		val apkFile = File(cacheDir, "update.apk")
		try {
			sourceFile.copyTo(apkFile, overwrite = true)
		} catch (e: IOException) {
			throw IllegalStateException("Failed to copy APK to cache: ${e.localizedMessage}")
		}
		Log.d(tag, "installApk: opening installer for $path")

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
	}
}
