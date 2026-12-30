package com.example.clima_weather_app

import android.content.Intent
import android.util.Base64
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.security.MessageDigest
import java.security.SecureRandom
import java.util.concurrent.Executors
import javax.crypto.SecretKeyFactory
import javax.crypto.spec.PBEKeySpec

class MainActivity : FlutterActivity() {
    private val worker = Executors.newSingleThreadExecutor()
    private val prefs by lazy { getSharedPreferences("clima", MODE_PRIVATE) }
    private var account = ""

    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        account = ""
        MethodChannel(engine.dartExecutor.binaryMessenger, "clima/local").setMethodCallHandler { call, result ->
            if (call.method == "share") {
                val intent = Intent(Intent.ACTION_SEND).apply {
                    type = "text/plain"
                    putExtra(Intent.EXTRA_TEXT, call.arguments as String)
                }
                startActivity(Intent.createChooser(intent, "Share forecast"))
                result.success(null)
                return@setMethodCallHandler
            }
            worker.execute {
                try {
                    val response = when (call.method) {
                        "login", "signup" -> authenticate(call.argument<String>("email")!!,
                            call.argument<String>("password")!!, call.method == "signup")
                        "logout" -> { account = ""; null }
                        "save" -> {
                            check(account.isNotEmpty())
                            check(prefs.edit().putString("profile:$account", call.arguments as String).commit())
                            null
                        }
                        else -> error("Unknown operation")
                    }
                    runOnUiThread { result.success(response) }
                } catch (e: Exception) {
                    runOnUiThread { result.error("local", "Unable to access local account", null) }
                }
            }
        }
    }

    private fun authenticate(email: String, password: String, create: Boolean): String? {
        val key = "password:$email"
        val stored = prefs.getString(key, null)
        if (create && stored != null) return "exists"
        val record = stored?.let { Base64.decode(it, Base64.NO_WRAP) }
        val salt = record?.copyOfRange(0, 16) ?: ByteArray(16).also { SecureRandom().nextBytes(it) }
        val spec = PBEKeySpec(password.toCharArray(), salt, 600000, 256)
        val hash = try {
            SecretKeyFactory.getInstance("PBKDF2WithHmacSHA256").generateSecret(spec).encoded
        } finally { spec.clearPassword() }
        if (create) {
            check(prefs.edit().putString(key, Base64.encodeToString(salt + hash, Base64.NO_WRAP)).commit())
        } else if (record == null || !MessageDigest.isEqual(hash, record.copyOfRange(16, record.size))) {
            return "invalid"
        }
        account = email
        return prefs.getString("profile:$email", "{}")
    }

    override fun onDestroy() {
        worker.shutdown()
        super.onDestroy()
    }
}
