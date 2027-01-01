package com.kidsfit.kidsfit

import android.app.Activity
import android.content.Intent
import android.media.AudioAttributes
import android.media.SoundPool
import android.net.Uri
import java.io.File
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val CHANNEL = "kidsfit/backup_documents"
        private const val SOUND_CHANNEL = "kidsfit/sound"
        private const val PICK_BACKUP = 9101
        private const val SAVE_BACKUP = 9102
        private const val MAX_BACKUP_BYTES = 64L * 1024 * 1024
    }

    private var pendingPick: MethodChannel.Result? = null
    private var pendingSave: MethodChannel.Result? = null
    private var pendingSaveSource: File? = null
    private var soundPool: SoundPool? = null
    private val soundIds = mutableMapOf<String, Int>()

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val attributes = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_GAME)
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
            .build()
        val pool = SoundPool.Builder()
            .setMaxStreams(3)
            .setAudioAttributes(attributes)
            .build()
        soundPool = pool
        soundIds["start"] = pool.load(this, R.raw.kidsfit_start, 1)
        soundIds["step"] = pool.load(this, R.raw.kidsfit_step, 1)
        soundIds["finish"] = pool.load(this, R.raw.kidsfit_finish, 1)
        soundIds["stop"] = pool.load(this, R.raw.kidsfit_stop, 1)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, SOUND_CHANNEL).setMethodCallHandler { call, result ->
            if (call.method != "play") {
                result.notImplemented()
                return@setMethodCallHandler
            }
            val cue = call.argument<String>("cue")
            val soundId = if (cue == null) null else soundIds[cue]
            if (soundId == null) {
                result.success(false)
                return@setMethodCallHandler
            }
            try {
                // Soft, short cues only. Failure to play must never block a workout.
                result.success(pool.play(soundId, 0.72f, 0.72f, 1, 0, 1f) != 0)
            } catch (_: Exception) {
                result.success(false)
            }
        }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "pickBackup" -> {
                    if (pendingPick != null || pendingSave != null) {
                        result.error("busy", "另一个文件选择操作正在进行。", null)
                        return@setMethodCallHandler
                    }
                    val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                        addCategory(Intent.CATEGORY_OPENABLE)
                        type = "application/octet-stream"
                        putExtra(
                            Intent.EXTRA_MIME_TYPES,
                            arrayOf("application/octet-stream", "application/json", "text/plain"),
                        )
                    }
                    pendingPick = result
                    try {
                        startActivityForResult(intent, PICK_BACKUP)
                    } catch (error: Exception) {
                        pendingPick = null
                        result.error("unavailable", error.message, null)
                    }
                }
                "saveBackup" -> {
                    if (pendingPick != null || pendingSave != null) {
                        result.error("busy", "另一个文件选择操作正在进行。", null)
                        return@setMethodCallHandler
                    }
                    val sourcePath = call.argument<String>("sourcePath")
                    val rawName = call.argument<String>("suggestedName") ?: "kidsfit-family-backup.kidsfit"
                    val source = if (sourcePath == null) null else File(sourcePath)
                    if (source == null || !source.isFile || source.length() <= 0 || source.length() > MAX_BACKUP_BYTES) {
                        result.error("invalid_source", "待保存的备份文件不存在或大小异常。", null)
                        return@setMethodCallHandler
                    }
                    val name = rawName.replace(Regex("[^A-Za-z0-9._-]"), "_").ifBlank { "kidsfit-family-backup.kidsfit" }
                    val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                        addCategory(Intent.CATEGORY_OPENABLE)
                        type = "application/octet-stream"
                        putExtra(Intent.EXTRA_TITLE, if (name.endsWith(".kidsfit")) name else "$name.kidsfit")
                    }
                    pendingSaveSource = source
                    pendingSave = result
                    try {
                        startActivityForResult(intent, SAVE_BACKUP)
                    } catch (error: Exception) {
                        pendingSave = null
                        pendingSaveSource = null
                        result.error("unavailable", error.message, null)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        soundPool?.release()
        soundPool = null
        soundIds.clear()
        super.cleanUpFlutterEngine(flutterEngine)
    }

    @Deprecated("FlutterActivity result bridge for the system document picker")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode == PICK_BACKUP) {
            val result = pendingPick
            pendingPick = null
            if (result == null) return
            if (resultCode != Activity.RESULT_OK || data?.data == null) {
                result.success(null)
                return
            }
            try {
                val target = copyToCache(data.data!!)
                result.success(target.absolutePath)
            } catch (error: Exception) {
                result.error("read_failed", error.message ?: "无法读取备份文件。", null)
            }
            return
        }
        if (requestCode == SAVE_BACKUP) {
            val result = pendingSave
            val source = pendingSaveSource
            pendingSave = null
            pendingSaveSource = null
            if (result == null) return
            if (resultCode != Activity.RESULT_OK || data?.data == null || source == null) {
                result.success(false)
                return
            }
            try {
                val output = contentResolver.openOutputStream(data.data!!)
                    ?: throw IllegalStateException("系统没有返回可写入的位置。")
                output.use { out ->
                    source.inputStream().use { input -> input.copyTo(out) }
                }
                result.success(true)
            } catch (error: Exception) {
                result.error("write_failed", error.message ?: "无法保存备份文件。", null)
            }
            return
        }
        super.onActivityResult(requestCode, resultCode, data)
    }

    private fun copyToCache(uri: Uri): File {
        val input = contentResolver.openInputStream(uri)
            ?: throw IllegalStateException("无法打开所选文件。")
        val target = File(cacheDir, "kidsfit-import-${System.currentTimeMillis()}.kidsfit")
        try {
            input.use { source ->
                target.outputStream().use { sink ->
                    val buffer = ByteArray(64 * 1024)
                    var total = 0L
                    while (true) {
                        val read = source.read(buffer)
                        if (read < 0) break
                        total += read
                        if (total > MAX_BACKUP_BYTES) {
                            throw IllegalArgumentException("备份文件超过 64 MB，当前版本无法读取。")
                        }
                        sink.write(buffer, 0, read)
                    }
                }
            }
            if (target.length() <= 0) throw IllegalArgumentException("备份文件为空。")
            return target
        } catch (error: Exception) {
            target.delete()
            throw error
        }
    }
}
