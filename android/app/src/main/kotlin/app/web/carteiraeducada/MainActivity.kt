package app.web.carteiraeducada

import android.content.ActivityNotFoundException
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.OpenableColumns
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.File

class MainActivity : FlutterFragmentActivity() {
    companion object {
        private const val CHANNEL = "app.web.carteiraeducada/backup_platform"
        private const val MAX_JSON_BYTES = 10 * 1024 * 1024
    }

    private data class AiAppSpec(
        val id: String,
        val name: String,
        val packageName: String,
    )

    private val aiApps = listOf(
        AiAppSpec(id = "chatgpt", name = "ChatGPT", packageName = "com.openai.chatgpt"),
        AiAppSpec(id = "gemini", name = "Gemini", packageName = "com.google.android.apps.bard"),
        AiAppSpec(id = "claude", name = "Claude", packageName = "com.anthropic.claude"),
        AiAppSpec(id = "perplexity", name = "Perplexity", packageName = "ai.perplexity.app.android"),
        AiAppSpec(id = "copilot", name = "Copilot", packageName = "com.microsoft.copilot"),
        AiAppSpec(id = "deepseek", name = "DeepSeek", packageName = "com.deepseek.chat"),
    )

    private var backupChannel: MethodChannel? = null
    private var pendingIncomingFile: Map<String, String>? = null
    private var dartReady = false

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        handleIncomingIntent(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        handleIncomingIntent(intent)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
        backupChannel = channel
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "getInstalledAiApps" -> result.success(installedAiAppsPayload())
                "shareFileToApp" -> {
                    val filePath = call.argument<String>("filePath")
                    val mimeType = call.argument<String>("mimeType") ?: "application/json"
                    val packageName = call.argument<String>("packageName")
                    val text = call.argument<String>("text")
                    if (filePath.isNullOrBlank() || packageName.isNullOrBlank()) {
                        result.success(false)
                    } else {
                        result.success(
                            shareFileToApp(
                                filePath = filePath,
                                mimeType = mimeType,
                                targetPackage = packageName,
                                text = text,
                            ),
                        )
                    }
                }
                "getInitialIncomingFile" -> {
                    dartReady = true
                    val payload = pendingIncomingFile
                    pendingIncomingFile = null
                    result.success(payload)
                }
                "openExternalUrl" -> {
                    val url = call.argument<String>("url")
                    val androidPackage = call.argument<String>("androidPackage")
                    if (url.isNullOrBlank()) {
                        result.success(false)
                    } else {
                        result.success(openExternalUrl(url, androidPackage))
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun installedAiAppsPayload(): List<Map<String, String>> {
        return aiApps.filter { isPackageInstalled(it.packageName) }.map { app ->
            mapOf(
                "id" to app.id,
                "name" to app.name,
                "packageName" to app.packageName,
            )
        }
    }

    private fun isPackageInstalled(packageName: String): Boolean {
        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                packageManager.getPackageInfo(
                    packageName,
                    PackageManager.PackageInfoFlags.of(0),
                )
            } else {
                @Suppress("DEPRECATION")
                packageManager.getPackageInfo(packageName, 0)
            }
            true
        } catch (_: PackageManager.NameNotFoundException) {
            false
        }
    }

    private fun openExternalUrl(url: String, androidPackage: String? = null): Boolean {
        val uri = try {
            Uri.parse(url)
        } catch (_: Exception) {
            return false
        }

        // Nível 1: tenta abrir o app instalado diretamente (link ou launcher do pacote).
        if (!androidPackage.isNullOrBlank() && isPackageInstalled(androidPackage)) {
            val targetedIntent = Intent(Intent.ACTION_VIEW, uri).apply {
                setPackage(androidPackage)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            try {
                startActivity(targetedIntent)
                return true
            } catch (_: ActivityNotFoundException) {
                val launchIntent = packageManager.getLaunchIntentForPackage(androidPackage)?.apply {
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                if (launchIntent != null) {
                    try {
                        startActivity(launchIntent)
                        return true
                    } catch (_: Exception) {
                        // Continua para o fallback web/sistema.
                    }
                }
            } catch (_: Exception) {
                // Continua para o fallback web/sistema.
            }
        }

        // Nível 2: fallback web/sistema.
        return try {
            val intent = Intent(Intent.ACTION_VIEW, uri).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(intent)
            true
        } catch (_: ActivityNotFoundException) {
            false
        } catch (_: Exception) {
            false
        }
    }

    private fun shareFileToApp(
        filePath: String,
        mimeType: String,
        targetPackage: String,
        text: String?,
    ): Boolean {
        val file = File(filePath)
        if (!file.exists()) return false
        val uri = FileProvider.getUriForFile(
            this,
            "${applicationContext.packageName}.backup_provider",
            file,
        )
        val shareIntent = Intent(Intent.ACTION_SEND).apply {
            type = mimeType
            putExtra(Intent.EXTRA_STREAM, uri)
            if (!text.isNullOrBlank()) {
                putExtra(Intent.EXTRA_TEXT, text)
            }
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            setPackage(targetPackage)
        }
        grantUriPermission(targetPackage, uri, Intent.FLAG_GRANT_READ_URI_PERMISSION)
        return try {
            startActivity(shareIntent)
            true
        } catch (_: ActivityNotFoundException) {
            false
        }
    }

    private fun handleIncomingIntent(incomingIntent: Intent?) {
        if (incomingIntent == null) return
        val uri: Uri? = when (incomingIntent.action) {
            Intent.ACTION_VIEW -> incomingIntent.data
            Intent.ACTION_SEND -> {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                    incomingIntent.getParcelableExtra(Intent.EXTRA_STREAM, Uri::class.java)
                } else {
                    @Suppress("DEPRECATION")
                    incomingIntent.getParcelableExtra(Intent.EXTRA_STREAM)
                }
            }
            else -> null
        }
        if (uri == null) return

        val payload = readIncomingUri(uri) ?: return
        incomingIntent.action = null
        val channel = backupChannel
        if (dartReady && channel != null) {
            channel.invokeMethod("onIncomingFile", payload)
        } else {
            pendingIncomingFile = payload
        }
    }

    private fun readIncomingUri(uri: Uri): Map<String, String>? {
        return try {
            val bytes = contentResolver.openInputStream(uri)?.use { stream ->
                val out = ByteArrayOutputStream()
                val buffer = ByteArray(8192)
                var total = 0
                while (true) {
                    val read = stream.read(buffer)
                    if (read <= 0) break
                    total += read
                    if (total > MAX_JSON_BYTES) return null
                    out.write(buffer, 0, read)
                }
                out.toByteArray()
            } ?: return null
            val content = bytes.toString(Charsets.UTF_8)
            val name = queryFileName(uri) ?: "Relatorio.json"
            mapOf("name" to name, "content" to content)
        } catch (_: Exception) {
            null
        }
    }

    private fun queryFileName(uri: Uri): String? {
        if (uri.scheme == "content") {
            contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)?.use { cursor ->
                if (cursor.moveToFirst()) {
                    val idx = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                    if (idx >= 0) {
                        val value = cursor.getString(idx)
                        if (!value.isNullOrBlank()) return value
                    }
                }
            }
        }
        return uri.lastPathSegment?.takeIf { it.isNotBlank() }
    }
}
