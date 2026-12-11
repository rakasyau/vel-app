package id.vel.vel_app

import android.Manifest
import android.content.pm.PackageManager
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val permissionChannelName = "vel_ar_permissions"
    private val cameraRequestCode = 9001
    private var pendingPermissionResult: MethodChannel.Result? = null
    private var arController: VelArSessionController? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        arController = VelArSessionController(
            activity = this,
            messenger = flutterEngine.dartExecutor.binaryMessenger,
            textureRegistry = flutterEngine.renderer,
        )

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, permissionChannelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "ensureCameraPermission" -> handleCameraPermission(result)
                    else -> result.notImplemented()
                }
            }
    }

    private fun handleCameraPermission(result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M ||
            checkSelfPermission(Manifest.permission.CAMERA) == PackageManager.PERMISSION_GRANTED
        ) {
            result.success(true)
            return
        }
        pendingPermissionResult?.error("CANCELLED", "Superseded by newer permission request", null)
        pendingPermissionResult = result
        requestPermissions(arrayOf(Manifest.permission.CAMERA), cameraRequestCode)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == cameraRequestCode) {
            val granted = grantResults.isNotEmpty() &&
                grantResults[0] == PackageManager.PERMISSION_GRANTED
            pendingPermissionResult?.success(granted)
            pendingPermissionResult = null
        }
    }

    override fun onDestroy() {
        arController?.dispose()
        arController = null
        super.onDestroy()
    }
}
