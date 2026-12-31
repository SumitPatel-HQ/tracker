package com.mindfulspend.mindful_spend

import android.content.ActivityNotFoundException
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.view.WindowManager
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.FileNotFoundException
import java.io.IOException

class MainActivity : FlutterFragmentActivity() {
    private val appInfoChannel = "com.mindfulspend.mindful_spend/app_info"
    private val backupIoChannel = "com.mindfulspend.mindful_spend/backup_io"

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Default ON: block screenshots, screen recording, and recents previews (F-018).
        window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, appInfoChannel)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getVersionInfo" -> {
                        try {
                            val info = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                                packageManager.getPackageInfo(
                                    packageName,
                                    PackageManager.PackageInfoFlags.of(0),
                                )
                            } else {
                                @Suppress("DEPRECATION")
                                packageManager.getPackageInfo(packageName, 0)
                            }
                            val buildCode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                                info.longVersionCode
                            } else {
                                @Suppress("DEPRECATION")
                                info.versionCode.toLong()
                            }
                            result.success(
                                mapOf(
                                    "versionName" to info.versionName,
                                    "buildCode" to buildCode,
                                ),
                            )
                        } catch (_: Exception) {
                            result.success(null)
                        }
                    }

                    "openUrl" -> {
                        val rawUrl = call.argument<String>("url")
                        val uri = rawUrl?.let(Uri::parse)
                        if (uri == null || uri.scheme != "https" || uri.host.isNullOrEmpty()) {
                            result.success(false)
                            return@setMethodCallHandler
                        }
                        val intent = Intent(Intent.ACTION_VIEW, uri).apply {
                            addCategory(Intent.CATEGORY_BROWSABLE)
                        }
                        try {
                            startActivity(intent)
                            result.success(true)
                        } catch (_: ActivityNotFoundException) {
                            result.success(false)
                        } catch (_: SecurityException) {
                            result.success(false)
                        }
                    }

                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, backupIoChannel)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "readDocument" -> {
                        val rawUri = call.argument<String>("uri")
                        val maxBytes = call.argument<Number>("maxBytes")?.toLong()
                        if (rawUri.isNullOrBlank()) {
                            result.error("invalid_uri", "Document URI is required.", null)
                            return@setMethodCallHandler
                        }
                        if (maxBytes == null || maxBytes <= 0L) {
                            result.error("invalid_max_bytes", "maxBytes must be a positive integer.", null)
                            return@setMethodCallHandler
                        }
                        val uri = try {
                            Uri.parse(rawUri)
                        } catch (_: Exception) {
                            result.error("invalid_uri", "Document URI could not be parsed.", null)
                            return@setMethodCallHandler
                        }
                        if (uri.scheme != "content" && uri.scheme != "file") {
                            result.error("invalid_uri", "Only content:// and file:// URIs are supported.", null)
                            return@setMethodCallHandler
                        }
                        readDocumentBounded(uri, maxBytes, result)
                    }

                    else -> result.notImplemented()
                }
            }
    }

    private fun readDocumentBounded(
        uri: Uri,
        maxBytes: Long,
        result: MethodChannel.Result,
    ) {
        Thread {
            try {
                val inputStream = contentResolver.openInputStream(uri)
                if (inputStream == null) {
                    runOnUiThread {
                        result.error("file_not_found", "Could not open document stream.", null)
                    }
                    return@Thread
                }
                val bytes = inputStream.use { stream ->
                    val output = ByteArrayOutputStream()
                    val buffer = ByteArray(8192)
                    var total = 0L
                    while (true) {
                        val remainingUntilLimit = maxBytes - total
                        val toRead = if (remainingUntilLimit >= buffer.size.toLong()) {
                            buffer.size
                        } else {
                            (remainingUntilLimit + 1L).toInt()
                        }
                        val read = stream.read(buffer, 0, toRead)
                        if (read == -1) break
                        total += read.toLong()
                        if (total > maxBytes) {
                            runOnUiThread {
                                result.error("file_too_large", "Document exceeds maximum allowed size.", null)
                            }
                            return@Thread
                        }
                        output.write(buffer, 0, read)
                    }
                    output.toByteArray()
                }
                runOnUiThread { result.success(bytes) }
            } catch (_: SecurityException) {
                runOnUiThread {
                    result.error("security_error", "Permission denied while reading document.", null)
                }
            } catch (_: FileNotFoundException) {
                runOnUiThread {
                    result.error("file_not_found", "Document could not be found.", null)
                }
            } catch (_: IOException) {
                runOnUiThread {
                    result.error("io_error", "Failed to read document.", null)
                }
            } catch (_: Exception) {
                runOnUiThread {
                    result.error("read_error", "Unexpected error while reading document.", null)
                }
            }
        }.start()
    }
}
