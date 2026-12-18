package jp.voltgen.voltgen_ring

import android.view.WindowManager
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import jp.voltgen.voltgen_ring.ring.RingBridge

// A FragmentActivity: the device unlock prompt (local_auth) needs one.
class MainActivity : FlutterFragmentActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        RingBridge.attach(this, flutterEngine.dartExecutor.binaryMessenger)
        // lib/privacy_cover.dart: while on, the window is left out of the
        // recents thumbnail (and of screenshots). Handlers run on the main thread.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "jp.voltgen/privacy")
            .setMethodCallHandler { call, result ->
                if (call.method == "setSecure") {
                    if (call.argument<Boolean>("on") == true) {
                        window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
                    } else {
                        window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
                    }
                    result.success(null)
                } else {
                    result.notImplemented()
                }
            }
    }

    override fun onDestroy() {
        RingBridge.detach(this)
        super.onDestroy()
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        RingBridge.onPermissionResult(requestCode, grantResults)
    }
}
