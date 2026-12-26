package com.leitex.labra

import android.content.ContentResolver
import android.content.Intent
import android.net.Uri
import android.os.Bundle
import android.provider.OpenableColumns
import android.view.WindowManager
import androidx.core.content.IntentCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import kotlin.concurrent.thread

class MainActivity : FlutterActivity() {
    // A file from another app that Dart hasn't taken yet.
    private var waiting: Uri? = null
    private var files: MethodChannel? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        // Before Dart starts, and not again if Android only brings the app back.
        val isNew = savedInstanceState == null &&
            intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY == 0
        if (isNew) waiting = fileIn(intent)
        super.onCreate(savedInstanceState)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        waiting = fileIn(intent) ?: return
        files?.invokeMethod("ready", null)
    }

    // Only from other apps, which give it through Android and not as a path.
    private fun fileIn(intent: Intent): Uri? = when (intent.action) {
        Intent.ACTION_VIEW -> intent.data
        Intent.ACTION_SEND ->
            IntentCompat.getParcelableExtra(intent, Intent.EXTRA_STREAM, Uri::class.java)
        else -> null
    }?.takeIf { it.scheme == ContentResolver.SCHEME_CONTENT }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        // See keep_awake.dart.
        MethodChannel(messenger, "labra/screen").setMethodCallHandler { call, result ->
            if (call.method == "keepAwake") {
                val flag = WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON
                if (call.arguments == true) window.addFlags(flag) else window.clearFlags(flag)
                result.success(null)
            } else {
                result.notImplemented()
            }
        }
        // See incoming_files.dart.
        files = MethodChannel(messenger, "labra/files").apply {
            setMethodCallHandler { call, result ->
                if (call.method == "take") take(result) else result.notImplemented()
            }
        }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        files = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    // Gives the name and the content of the file. The content is missing if the
    // other app doesn't give it.
    private fun take(result: MethodChannel.Result) {
        val uri = waiting ?: return result.success(null)
        waiting = null
        thread {
            val name = runCatching { nameOf(uri) }.getOrNull() ?: uri.lastPathSegment ?: ""
            val bytes = try {
                contentResolver.openInputStream(uri)?.use { it.readBytes() }
            } catch (_: Exception) {
                null
            } catch (_: OutOfMemoryError) {
                null
            }
            runOnUiThread { result.success(mapOf("name" to name, "bytes" to bytes)) }
        }
    }

    private fun nameOf(uri: Uri): String? =
        contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)
            ?.use { if (it.moveToFirst()) it.getString(0) else null }
}
