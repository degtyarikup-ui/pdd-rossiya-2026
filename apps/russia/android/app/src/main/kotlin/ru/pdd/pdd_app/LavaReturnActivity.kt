package ru.pdd.pdd_app

import android.app.Activity
import android.content.Intent
import android.os.Bundle

/** Only bring the original checkout to the foreground. No return data is trusted. */
class LavaReturnActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (intent.dataString == "pdd-ru-pay://return") {
            startActivity(Intent(this, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP
            })
        }
        finish()
    }
}
