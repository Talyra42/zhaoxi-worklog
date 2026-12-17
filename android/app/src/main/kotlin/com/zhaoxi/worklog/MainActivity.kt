package com.zhaoxi.worklog

import android.app.Activity
import android.content.Intent
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var pendingExportResult: MethodChannel.Result? = null
    private var pendingExportContent: String? = null
    private var pendingImportResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            SYSTEM_COLOR_CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "getSystemAccentColor" -> result.success(readSystemAccentColor())
                else -> result.notImplemented()
            }
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            FILES_CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "exportJson" -> startExport(
                    call.argument<String>("filename"),
                    call.argument<String>("content"),
                    result,
                )
                "importJson" -> startImport(result)
                else -> result.notImplemented()
            }
        }
    }

    /// 读取 Android 12+ 的系统壁纸强调色；旧系统或读取失败时返回 null。
    private fun readSystemAccentColor(): Long? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return null
        return try {
            val id = resources.getIdentifier(
                "system_accent1_500",
                "color",
                "android",
            )
            if (id == 0) {
                null
            } else {
                resources.getColor(id, theme).toLong() and 0xFFFFFFFFL
            }
        } catch (_: Exception) {
            null
        }
    }

    private fun startExport(
        filename: String?,
        content: String?,
        result: MethodChannel.Result,
    ) {
        if (pendingExportResult != null || pendingImportResult != null) {
            result.error("BUSY", "Another file operation is already in progress", null)
            return
        }
        if (filename.isNullOrBlank() || content == null) {
            result.error("INVALID_ARGUMENT", "Missing filename or content", null)
            return
        }
        val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = "application/json"
            putExtra(Intent.EXTRA_TITLE, filename)
        }
        pendingExportContent = content
        pendingExportResult = result
        try {
            startActivityForResult(intent, EXPORT_REQUEST)
        } catch (error: Exception) {
            pendingExportContent = null
            pendingExportResult = null
            result.error("UNAVAILABLE", error.message ?: "File picker unavailable", null)
        }
    }

    private fun startImport(result: MethodChannel.Result) {
        if (pendingImportResult != null || pendingExportResult != null) {
            result.error("BUSY", "Another file operation is already in progress", null)
            return
        }
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = "*/*"
            putExtra(
                Intent.EXTRA_MIME_TYPES,
                arrayOf("application/json", "text/plain", "application/octet-stream"),
            )
        }
        pendingImportResult = result
        try {
            startActivityForResult(intent, IMPORT_REQUEST)
        } catch (error: Exception) {
            pendingImportResult = null
            result.error("UNAVAILABLE", error.message ?: "File picker unavailable", null)
        }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)

        if (requestCode == EXPORT_REQUEST) {
            val result = pendingExportResult ?: return
            val content = pendingExportContent
            pendingExportResult = null
            pendingExportContent = null
            val uri = data?.data
            if (resultCode != Activity.RESULT_OK || uri == null || content == null) {
                result.success(null)
                return
            }
            try {
                val stream = contentResolver.openOutputStream(uri, "wt")
                    ?: throw IllegalStateException("Unable to open output stream")
                stream.bufferedWriter(Charsets.UTF_8).use { writer ->
                    writer.write(content)
                }
                result.success(true)
            } catch (error: Exception) {
                result.error("WRITE_FAILED", error.message ?: "Unable to write backup", null)
            }
            return
        }

        if (requestCode == IMPORT_REQUEST) {
            val result = pendingImportResult ?: return
            pendingImportResult = null
            val uri = data?.data
            if (resultCode != Activity.RESULT_OK || uri == null) {
                result.success(null)
                return
            }
            try {
                val declaredSize = contentResolver.openAssetFileDescriptor(uri, "r")?.use {
                    it.length
                } ?: -1L
                if (declaredSize > MAX_BACKUP_BYTES) {
                    result.error("TOO_LARGE", "Backup file is too large", null)
                    return
                }
                val stream = contentResolver.openInputStream(uri)
                    ?: throw IllegalStateException("Unable to open input stream")
                val text = stream.bufferedReader(Charsets.UTF_8).use { it.readText() }
                if (text.toByteArray(Charsets.UTF_8).size > MAX_BACKUP_BYTES) {
                    result.error("TOO_LARGE", "Backup file is too large", null)
                    return
                }
                result.success(text)
            } catch (error: Exception) {
                result.error("READ_FAILED", error.message ?: "Unable to read backup", null)
            }
        }
    }

    companion object {
        private const val SYSTEM_COLOR_CHANNEL = "com.zhaoxi.worklog/system_color"
        private const val FILES_CHANNEL = "com.zhaoxi.worklog/files"
        private const val EXPORT_REQUEST = 41201
        private const val IMPORT_REQUEST = 41202
        private const val MAX_BACKUP_BYTES = 5 * 1024 * 1024L
    }
}
