package com.mindfulspend.mindful_spend

import android.os.Bundle
import android.view.WindowManager
import io.flutter.embedding.android.FlutterFragmentActivity

class MainActivity : FlutterFragmentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Default ON: block screenshots, screen recording, and recents previews (F-018).
        window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
    }
}
