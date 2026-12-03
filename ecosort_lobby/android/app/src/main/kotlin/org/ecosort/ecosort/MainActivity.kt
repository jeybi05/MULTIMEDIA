package org.ecosort.ecosort

import android.media.AudioAttributes
import android.media.MediaPlayer
import android.media.SoundPool
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.Base64
import androidx.lifecycle.Lifecycle
import io.flutter.FlutterInjector
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.security.KeyStore
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

class MainActivity : FlutterActivity() {
    private var pool: SoundPool? = null
    private var music: MediaPlayer? = null
    private var musicAsset: String? = null
    private val sounds = mutableMapOf<String, Int>()
    private var currentStream = 0
    private val cues = listOf(
        "countdown", "start", "grab", "correct", "incorrect", "missed",
        "combo", "low", "complete", "fail", "button"
    )
    private val configuration by lazy {
        getSharedPreferences("ecosort-local", MODE_PRIVATE)
    }
    private val sessionKeyAlias = "ecosort-remembered-session"

    private fun sessionKey(create: Boolean): SecretKey? {
        val store = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
        val existing = store.getKey(sessionKeyAlias, null) as? SecretKey
        if (existing != null || !create) return existing
        val generator = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore")
        generator.init(
            KeyGenParameterSpec.Builder(
                sessionKeyAlias,
                KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT
            ).setBlockModes(KeyProperties.BLOCK_MODE_GCM)
                .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
                .setKeySize(256)
                .build()
        )
        return generator.generateKey()
    }

    private fun readRememberedSession(): String? {
        val encrypted = configuration.getString(sessionKeyAlias, null) ?: return null
        val key = sessionKey(false) ?: return null
        val (iv, payload) = encrypted.split(':', limit = 2)
        val cipher = Cipher.getInstance("AES/GCM/NoPadding")
        cipher.init(Cipher.DECRYPT_MODE, key, GCMParameterSpec(128, Base64.decode(iv, Base64.NO_WRAP)))
        return cipher.doFinal(Base64.decode(payload, Base64.NO_WRAP)).toString(Charsets.UTF_8)
    }

    private fun writeRememberedSession(value: String?) {
        val editor = configuration.edit()
        if (value == null) {
            editor.remove(sessionKeyAlias)
        } else {
            val cipher = Cipher.getInstance("AES/GCM/NoPadding")
            cipher.init(Cipher.ENCRYPT_MODE, sessionKey(true))
            val iv = Base64.encodeToString(cipher.iv, Base64.NO_WRAP)
            val payload = Base64.encodeToString(cipher.doFinal(value.toByteArray()), Base64.NO_WRAP)
            editor.putString(sessionKeyAlias, "$iv:$payload")
        }
        check(editor.commit())
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "ecosort/local")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "readRememberedSession", "writeRememberedSession" -> {
                        try {
                            if (call.method == "readRememberedSession") {
                                result.success(readRememberedSession())
                            } else {
                                writeRememberedSession(call.arguments as String?)
                                result.success(null)
                            }
                        } catch (_: Exception) {
                            result.error("session_storage", "Secure session storage unavailable", null)
                        }
                    }
                    "readExpedition" -> result.success(
                        configuration.getString("expedition-session-" + call.arguments, null)
                    )
                    "listCampaignProfiles" -> result.success(
                        configuration.all.keys.filter { it.startsWith("campaign-") }
                            .map { it.removePrefix("campaign-") }
                    )
                    "writeExpedition" -> {
                        val namespace = call.argument<String>("namespace")
                        val value = call.argument<String>("value")
                        if (namespace == null || value == null) {
                            result.error("storage", "Invalid expedition data", null)
                        } else {
                            Thread {
                                val saved = configuration.edit()
                                    .putString("expedition-session-$namespace", value).commit()
                                runOnUiThread {
                                    if (saved) result.success(null)
                                    else result.error("storage", "Could not save expedition", null)
                                }
                            }.start()
                        }
                    }
                    "readProgress" -> result.success(configuration.getString("campaign-" + call.arguments, null))
                    "writeProgress" -> {
                        val profile = call.argument<String>("profile")
                        val value = call.argument<String>("value")
                        if (profile == null || value == null) {
                            result.error("storage", "Invalid progress data", null)
                        } else {
                            Thread {
                                val saved = configuration.edit().putString("campaign-$profile", value).commit()
                                runOnUiThread {
                                    if (saved) result.success(null) else result.error("storage", "Could not save progress", null)
                                }
                            }.start()
                        }
                    }
                    "readSettings" -> result.success(configuration.getString("app-settings-" + call.arguments, null))
                    "writeSettings" -> {
                        val profile = call.argument<String>("profile")
                        val value = call.argument<String>("value")
                        if (profile == null || value == null) {
                            result.error("storage", "Invalid settings data", null)
                        } else {
                            Thread {
                                val saved = configuration.edit().putString("app-settings-$profile", value).commit()
                                runOnUiThread {
                                    if (saved) result.success(null) else result.error("storage", "Could not save settings", null)
                                }
                            }.start()
                        }
                    }
                    "readPreferences" -> result.success(listOf(
                        configuration.getBoolean("sound", true),
                        configuration.getBoolean("music", false),
                        configuration.getBoolean("haptics", true),
                        configuration.getBoolean("masterSound", true),
                        configuration.getBoolean("reducedMotion", false)
                    ))
                    "writePreferences" -> {
                        configuration.edit()
                            .putBoolean("sound", call.argument<Boolean>("sound") ?: true)
                            .putBoolean("music", call.argument<Boolean>("music") ?: false)
                            .putBoolean("haptics", call.argument<Boolean>("haptics") ?: true)
                            .putBoolean("masterSound", call.argument<Boolean>("masterSound") ?: true)
                            .putBoolean("reducedMotion", call.argument<Boolean>("reducedMotion") ?: false)
                            .apply()
                        result.success(null)
                    }
                    "prepareAudio" -> {
                        prepareAudio()
                        result.success(null)
                    }
                    "cue" -> {
                        if (lifecycle.currentState.isAtLeast(Lifecycle.State.RESUMED)) {
                            val args = call.arguments
                            if (args is Map<*, *>) {
                                val name = args["name"] as? String
                                val volume = (args["volume"] as? Number)?.toFloat() ?: 1f
                                playCue(name, volume)
                            } else {
                                playCue(args as? String, 1f)
                            }
                        }
                        result.success(null)
                    }
                    "music", "gardenMusic", "labMusic" -> {
                        val args = call.arguments
                        val enabled: Boolean
                        val volume: Float
                        if (args is Map<*, *>) {
                            enabled = args["enabled"] == true
                            volume = (args["volume"] as? Number)?.toFloat() ?: 0.7f
                        } else {
                            enabled = args == true
                            volume = 0.7f
                        }
                        if (enabled && volume > 0f && lifecycle.currentState.isAtLeast(Lifecycle.State.RESUMED)) {
                            val asset = when (call.method) {
                                "gardenMusic" -> "garden"
                                "labMusic" -> "laboratory"
                                else -> "harbor"
                            }
                            playMusic(asset, volume)
                        } else {
                            music?.pause()
                        }
                        result.success(null)
                    }
                    "setMusicVolume" -> {
                        val volume = (call.arguments as? Number)?.toFloat() ?: 0.7f
                        val scaled = (0.28f * volume).coerceIn(0f, 1f)
                        music?.setVolume(scaled, scaled)
                        if (scaled <= 0f) {
                            music?.pause()
                        }
                        result.success(null)
                    }
                    "silence" -> {
                        stopAudio()
                        result.success(null)
                    }
                    "releaseAudio" -> {
                        releaseAudio()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun assetPath(file: String): String =
        FlutterInjector.instance().flutterLoader().getLookupKeyForAsset("assets/audio/$file.wav")

    private fun prepareAudio() {
        if (pool != null) return
        val attributes = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_GAME)
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
            .build()
        val soundPool = SoundPool.Builder().setMaxStreams(1).setAudioAttributes(attributes).build()
        pool = soundPool
        for (name in cues) {
            runCatching { assets.openFd(assetPath(name)).use { fd -> sounds[name] = soundPool.load(fd, 1) } }
        }
    }

    private fun playCue(name: String?, volume: Float) {
        val sound = sounds[name] ?: return
        val scaled = (0.75f * volume).coerceIn(0f, 1f)
        if (scaled <= 0f) return
        if (currentStream != 0) pool?.stop(currentStream)
        currentStream = pool?.play(sound, scaled, scaled, 1, 0, 1f) ?: 0
    }

    private fun playMusic(asset: String, volume: Float) {
        if (musicAsset != asset) {
            music?.release()
            music = null
            musicAsset = null
        }
        val scaled = (0.28f * volume).coerceIn(0f, 1f)
        if (music == null) {
            val player = MediaPlayer()
            runCatching {
                assets.openFd(assetPath(asset)).use { fd ->
                    player.setDataSource(fd.fileDescriptor, fd.startOffset, fd.length)
                }
                player.setVolume(scaled, scaled)
                player.isLooping = true
                player.prepare()
            }.onSuccess {
                music = player
                musicAsset = asset
            }.onFailure { player.release() }
        } else {
            music?.setVolume(scaled, scaled)
        }
        music?.start()
    }

    private fun stopAudio() {
        if (currentStream != 0) pool?.stop(currentStream)
        currentStream = 0
        music?.pause()
    }

    private fun releaseAudio() {
        stopAudio()
        music?.release()
        music = null
        musicAsset = null
        pool?.release()
        pool = null
        sounds.clear()
    }

    override fun onPause() {
        stopAudio()
        super.onPause()
    }

    override fun onDestroy() {
        releaseAudio()
        super.onDestroy()
    }
}
