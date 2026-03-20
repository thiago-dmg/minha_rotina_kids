package com.example.minha_rotina_kids

import android.os.Bundle
import androidx.core.splashscreen.SplashScreen.Companion.installSplashScreen
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {

    override fun onCreate(savedInstanceState: Bundle?) {
        installSplashScreen()
        super.onCreate(savedInstanceState)
    }

    /** Quando o app é aberto via link (ex.: verify-email ou reset-password), envia /login como rota inicial. */
    override fun getInitialRoute(): String {
        val data = intent?.data ?: return super.getInitialRoute() ?: "/"
        if (data.scheme == "minharotinakids") return "/login"
        return super.getInitialRoute() ?: "/"
    }
}
