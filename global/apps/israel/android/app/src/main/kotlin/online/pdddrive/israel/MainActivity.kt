package online.pdddrive.israel

import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: io.flutter.embedding.engine.FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        StreakWidgetProvider.register(this, flutterEngine.dartExecutor.binaryMessenger)
    }
}
