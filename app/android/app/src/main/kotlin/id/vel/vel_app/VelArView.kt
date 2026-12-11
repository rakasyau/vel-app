package id.vel.vel_app

import android.app.Activity
import android.graphics.BitmapFactory
import android.opengl.GLES11Ext
import android.opengl.GLES20
import android.opengl.Matrix
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.util.Log
import android.view.WindowManager
import com.google.ar.core.ArCoreApk
import com.google.ar.core.AugmentedImage
import com.google.ar.core.AugmentedImageDatabase
import com.google.ar.core.Config
import com.google.ar.core.Coordinates2d
import com.google.ar.core.Frame
import com.google.ar.core.Session
import com.google.ar.core.TrackingState
import com.google.ar.core.exceptions.CameraNotAvailableException
import io.flutter.FlutterInjector
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.view.TextureRegistry
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.nio.FloatBuffer
import javax.microedition.khronos.egl.EGL10
import javax.microedition.khronos.egl.EGLConfig
import javax.microedition.khronos.egl.EGLContext
import javax.microedition.khronos.egl.EGLDisplay
import javax.microedition.khronos.egl.EGLSurface
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.sin

/**
 * Native ARCore AugmentedImage controller streaming directly to a Flutter
 * [TextureRegistry.SurfaceProducer] so Flutter overlays composite seamlessly
 * above the live camera preview on all Android GPU/SurfaceFlinger stacks.
 */
class VelArSessionController(
    private val activity: Activity,
    messenger: BinaryMessenger,
    private val textureRegistry: TextureRegistry,
) : MethodChannel.MethodCallHandler {

    private val channel = MethodChannel(messenger, "vel_ar_session")
    private val mainHandler = Handler(Looper.getMainLooper())

    private var producer: TextureRegistry.SurfaceProducer? = null
    @Volatile
    private var renderThread: ArRenderThread? = null
    private var startGeneration = 0

    @Volatile
    private var lastTracked: Boolean? = null

    init {
        channel.setMethodCallHandler(this)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "start" -> {
                val width = (call.argument<Int>("width") ?: 720).coerceIn(240, 1440)
                val height = (call.argument<Int>("height") ?: 1280).coerceIn(240, 2560)
                val topic = call.argument<String>("topic") ?: "kampung_naga"
                startSession(width, height, topic, result)
            }
            "resize" -> {
                val width = (call.argument<Int>("width") ?: 720).coerceIn(240, 1440)
                val height = (call.argument<Int>("height") ?: 1280).coerceIn(240, 2560)
                producer?.setSize(width, height)
                renderThread?.requestResize(width, height)
                result.success(null)
            }
            "setTopic" -> {
                val topic = call.argument<String>("topic") ?: "kampung_naga"
                renderThread?.setTopic(topic)
                result.success(null)
            }
            "stop" -> {
                stop()
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    private fun startSession(width: Int, height: Int, topic: String, result: MethodChannel.Result) {
        stop()
        val gen = ++startGeneration
        checkAvailabilityAndLaunch(gen, width, height, topic, retries = 0, result = result)
    }

    private fun checkAvailabilityAndLaunch(
        gen: Int,
        width: Int,
        height: Int,
        topic: String,
        retries: Int,
        result: MethodChannel.Result,
    ) {
        if (gen != startGeneration) {
            result.error("CANCELLED", "superseded", null)
            return
        }
        try {
            val availability = ArCoreApk.getInstance().checkAvailability(activity)
            if (availability.isTransient) {
                if (retries < 8) {
                    mainHandler.postDelayed(
                        { checkAvailabilityAndLaunch(gen, width, height, topic, retries + 1, result) },
                        250,
                    )
                } else {
                    result.error("UNAVAILABLE", "unsupported", null)
                }
                return
            }
            if (availability != ArCoreApk.Availability.SUPPORTED_INSTALLED) {
                result.error("UNAVAILABLE", "unsupported", null)
                return
            }

            val arSession = Session(activity)
            val db = AugmentedImageDatabase(arSession)
            val markerAssets = listOf(
                "kampung_naga" to "assets/images/marker.png",
                "pendopo_joglo" to "assets/images/marker_2_limas.png",
                "candi_borobudur" to "assets/images/marker_3_balok.png",
                "bedug_tabung" to "assets/images/marker_4_tabung.png",
            )
            var loadedCount = 0
            for ((markerName, assetPath) in markerAssets) {
                try {
                    val assetKey = FlutterInjector.instance()
                        .flutterLoader()
                        .getLookupKeyForAsset(assetPath)
                    val bitmap = activity.assets.open(assetKey).use { BitmapFactory.decodeStream(it) }
                    if (bitmap != null) {
                        db.addImage(markerName, bitmap, 0.12f)
                        bitmap.recycle()
                        loadedCount++
                    }
                } catch (_: Throwable) {
                    // Skip missing optional shape marker cleanly.
                }
            }
            if (loadedCount == 0) {
                arSession.close()
                result.error("UNAVAILABLE", "marker_missing", null)
                return
            }

            val config = Config(arSession).apply {
                augmentedImageDatabase = db
                focusMode = Config.FocusMode.AUTO
                planeFindingMode = Config.PlaneFindingMode.DISABLED
                lightEstimationMode = Config.LightEstimationMode.AMBIENT_INTENSITY
                updateMode = Config.UpdateMode.BLOCKING
            }
            arSession.configure(config)

            val surfaceProducer = textureRegistry.createSurfaceProducer()
            surfaceProducer.setSize(width, height)
            producer = surfaceProducer
            lastTracked = null

            val thread = ArRenderThread(
                activity = activity,
                mainHandler = mainHandler,
                arSession = arSession,
                producer = surfaceProducer,
                initialWidth = width,
                initialHeight = height,
                initialTopic = topic,
                onTracking = ::notifyTracking,
                onUnavailable = ::notifyUnavailable,
            )
            renderThread = thread
            thread.start()

            result.success(surfaceProducer.id())
        } catch (t: Throwable) {
            Log.w("VelArView", "ARCore start failed: ${t.message}", t)
            result.error("UNAVAILABLE", t.message ?: "ar_error", null)
        }
    }

    fun stop() {
        startGeneration++
        mainHandler.removeCallbacksAndMessages(null)
        val thread = renderThread
        renderThread = null
        thread?.shutdown()

        val surfaceProducer = producer
        producer = null
        surfaceProducer?.setCallback(null)
        surfaceProducer?.release()
        lastTracked = null
    }

    fun dispose() {
        stop()
        channel.setMethodCallHandler(null)
    }

    private fun notifyTracking(found: Boolean) {
        if (lastTracked == found) return
        lastTracked = found
        mainHandler.post {
            if (renderThread != null) {
                channel.invokeMethod("onTracking", found)
            }
        }
    }

    private fun notifyUnavailable(reason: String) {
        mainHandler.post {
            channel.invokeMethod("onUnavailable", reason)
        }
    }
}

private class ArRenderThread(
    private val activity: Activity,
    private val mainHandler: Handler,
    private val arSession: Session,
    private val producer: TextureRegistry.SurfaceProducer,
    initialWidth: Int,
    initialHeight: Int,
    initialTopic: String,
    private val onTracking: (Boolean) -> Unit,
    private val onUnavailable: (String) -> Unit,
) : Thread("VelArRenderThread") {

    @Volatile
    private var running = true
    @Volatile
    private var width = initialWidth
    @Volatile
    private var height = initialHeight
    @Volatile
    private var topic = initialTopic
    @Volatile
    private var pendingGeometryReset = true
    @Volatile
    private var surfaceDirty = false

    private val lock = Object()
    private var egl10: EGL10? = null
    private var eglDisplay: EGLDisplay = EGL10.EGL_NO_DISPLAY
    private var eglConfig: EGLConfig? = null
    private var eglContext: EGLContext = EGL10.EGL_NO_CONTEXT
    private var eglSurface: EGLSurface = EGL10.EGL_NO_SURFACE
    private var surfaceDestroyed = false

    init {
        producer.setCallback(object : TextureRegistry.SurfaceProducer.Callback {
            override fun onSurfaceAvailable() {
                synchronized(lock) {
                    surfaceDestroyed = false
                    surfaceDirty = true
                }
            }

            override fun onSurfaceDestroyed() {
                synchronized(lock) {
                    surfaceDestroyed = true
                    surfaceDirty = true
                }
            }
        })
    }

    fun requestResize(newWidth: Int, newHeight: Int) {
        synchronized(lock) {
            width = newWidth
            height = newHeight
            pendingGeometryReset = true
            surfaceDirty = true
        }
    }

    fun setTopic(newTopic: String) {
        topic = newTopic
    }

    fun shutdown() {
        running = false
        try {
            join(900)
        } catch (_: InterruptedException) {
        }
    }

    override fun run() {
        if (!initEgl()) {
            onUnavailable("egl_init_failed")
            closeAr()
            return
        }

        val viewMatrix = FloatArray(16)
        val projMatrix = FloatArray(16)
        val modelMatrix = FloatArray(16)
        val mvMatrix = FloatArray(16)
        val mvpMatrix = FloatArray(16)

        try {
            val textures = IntArray(1)
            GLES20.glGenTextures(1, textures, 0)
            val texId = textures[0]
            GLES20.glBindTexture(GLES11Ext.GL_TEXTURE_EXTERNAL_OES, texId)
            GLES20.glTexParameteri(GLES11Ext.GL_TEXTURE_EXTERNAL_OES, GLES20.GL_TEXTURE_WRAP_S, GLES20.GL_CLAMP_TO_EDGE)
            GLES20.glTexParameteri(GLES11Ext.GL_TEXTURE_EXTERNAL_OES, GLES20.GL_TEXTURE_WRAP_T, GLES20.GL_CLAMP_TO_EDGE)
            GLES20.glTexParameteri(GLES11Ext.GL_TEXTURE_EXTERNAL_OES, GLES20.GL_TEXTURE_MIN_FILTER, GLES20.GL_LINEAR)
            GLES20.glTexParameteri(GLES11Ext.GL_TEXTURE_EXTERNAL_OES, GLES20.GL_TEXTURE_MAG_FILTER, GLES20.GL_LINEAR)

            val bgRenderer = CameraBgRenderer(texId)
            val shapeRenderer = ArtifactMeshRenderer()

            arSession.setCameraTextureName(texId)
            arSession.resume()

            while (running) {
                var w = width
                var h = height
                var needReset = false
                var skipFrame = false
                synchronized(lock) {
                    if (surfaceDestroyed) {
                        destroyWindowSurface()
                        skipFrame = true
                    } else {
                        if (surfaceDirty) {
                            recreateWindowSurface()
                            surfaceDirty = false
                        }
                        if (eglSurface == EGL10.EGL_NO_SURFACE) {
                            skipFrame = true
                        } else {
                            w = width
                            h = height
                            needReset = pendingGeometryReset
                            pendingGeometryReset = false
                        }
                    }
                }

                if (skipFrame) {
                    sleep(16)
                    continue
                }

                if (needReset) {
                    GLES20.glViewport(0, 0, w, h)
                    arSession.setDisplayGeometry(displayRotation(), w, h)
                }

                val frame: Frame = arSession.update()
                GLES20.glClearColor(0.08f, 0.14f, 0.11f, 1.0f)
                GLES20.glClear(GLES20.GL_COLOR_BUFFER_BIT or GLES20.GL_DEPTH_BUFFER_BIT)
                bgRenderer.draw(frame)

                val camera = frame.camera
                if (camera.trackingState == TrackingState.TRACKING) {
                    camera.getViewMatrix(viewMatrix, 0)
                    camera.getProjectionMatrix(projMatrix, 0, 0.01f, 20.0f)
                    var anyFound = false
                    for (img in arSession.getAllTrackables(AugmentedImage::class.java)) {
                        if (img.trackingState == TrackingState.TRACKING) {
                            anyFound = true
                            img.centerPose.toMatrix(modelMatrix, 0)
                            Matrix.multiplyMM(mvMatrix, 0, viewMatrix, 0, modelMatrix, 0)
                            Matrix.multiplyMM(mvpMatrix, 0, projMatrix, 0, mvMatrix, 0)
                            shapeRenderer.draw(mvpMatrix, topic)
                        }
                    }
                    onTracking(anyFound)
                } else {
                    onTracking(false)
                }

                synchronized(lock) {
                    if (!surfaceDestroyed && eglSurface != EGL10.EGL_NO_SURFACE) {
                        egl10?.eglSwapBuffers(eglDisplay, eglSurface)
                    }
                }
                mainHandler.post {
                    if (running) producer.scheduleFrame()
                }
            }
        } catch (e: CameraNotAvailableException) {
            Log.w("VelArView", "Camera not available: ${e.message}", e)
            onUnavailable("camera_unavailable")
        } catch (e: SecurityException) {
            Log.w("VelArView", "Camera permission denied: ${e.message}", e)
            onUnavailable("camera_denied")
        } catch (t: Throwable) {
            if (running) {
                Log.w("VelArView", "AR render error: ${t.message}", t)
                onUnavailable(t.message ?: "ar_error")
            }
        } finally {
            closeAr()
            releaseEgl()
        }
    }

    private fun initEgl(): Boolean {
        val egl = javax.microedition.khronos.egl.EGLContext.getEGL() as EGL10
        egl10 = egl
        eglDisplay = egl.eglGetDisplay(EGL10.EGL_DEFAULT_DISPLAY)
        if (eglDisplay == EGL10.EGL_NO_DISPLAY) return false
        val version = IntArray(2)
        if (!egl.eglInitialize(eglDisplay, version)) return false

        val attribs = intArrayOf(
            EGL10.EGL_RENDERABLE_TYPE, 4,
            EGL10.EGL_RED_SIZE, 8,
            EGL10.EGL_GREEN_SIZE, 8,
            EGL10.EGL_BLUE_SIZE, 8,
            EGL10.EGL_ALPHA_SIZE, 8,
            EGL10.EGL_DEPTH_SIZE, 16,
            EGL10.EGL_NONE,
        )
        val configs = arrayOfNulls<EGLConfig>(1)
        val numConfigs = IntArray(1)
        if (!egl.eglChooseConfig(eglDisplay, attribs, configs, 1, numConfigs) || numConfigs[0] <= 0) {
            return false
        }
        val cfg = configs[0] ?: return false
        eglConfig = cfg

        val ctxAttribs = intArrayOf(0x3098, 2, EGL10.EGL_NONE)
        eglContext = egl.eglCreateContext(eglDisplay, cfg, EGL10.EGL_NO_CONTEXT, ctxAttribs)
        if (eglContext == EGL10.EGL_NO_CONTEXT) return false

        return recreateWindowSurface()
    }

    private fun recreateWindowSurface(): Boolean {
        destroyWindowSurface()
        val egl = egl10 ?: return false
        val cfg = eglConfig ?: return false
        val surface = producer.surface
        eglSurface = egl.eglCreateWindowSurface(eglDisplay, cfg, surface, null)
        if (eglSurface == EGL10.EGL_NO_SURFACE) return false
        if (!egl.eglMakeCurrent(eglDisplay, eglSurface, eglSurface, eglContext)) return false
        pendingGeometryReset = true
        return true
    }

    private fun destroyWindowSurface() {
        val egl = egl10 ?: return
        if (eglDisplay != EGL10.EGL_NO_DISPLAY && eglSurface != EGL10.EGL_NO_SURFACE) {
            egl.eglMakeCurrent(eglDisplay, EGL10.EGL_NO_SURFACE, EGL10.EGL_NO_SURFACE, EGL10.EGL_NO_CONTEXT)
            egl.eglDestroySurface(eglDisplay, eglSurface)
            eglSurface = EGL10.EGL_NO_SURFACE
        }
    }

    private fun releaseEgl() {
        destroyWindowSurface()
        val egl = egl10 ?: return
        if (eglDisplay != EGL10.EGL_NO_DISPLAY) {
            if (eglContext != EGL10.EGL_NO_CONTEXT) {
                egl.eglDestroyContext(eglDisplay, eglContext)
                eglContext = EGL10.EGL_NO_CONTEXT
            }
            egl.eglTerminate(eglDisplay)
            eglDisplay = EGL10.EGL_NO_DISPLAY
        }
    }

    private fun closeAr() {
        try {
            arSession.pause()
        } catch (_: Throwable) {
        }
        try {
            arSession.close()
        } catch (_: Throwable) {
        }
    }

    private fun displayRotation(): Int {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            activity.display?.rotation ?: android.view.Surface.ROTATION_0
        } else {
            @Suppress("DEPRECATION")
            (activity.getSystemService(Activity.WINDOW_SERVICE) as WindowManager)
                .defaultDisplay.rotation
        }
    }
}

private class CameraBgRenderer(private val textureId: Int) {
    private val quadCoords: FloatBuffer
    private val quadTexCoords: FloatBuffer
    private val program: Int
    private val posHandle: Int
    private val texHandle: Int
    private val samplerHandle: Int
    private var uvInitialized = false

    init {
        val verts = floatArrayOf(-1f, -1f, 1f, -1f, -1f, 1f, 1f, 1f)
        quadCoords = ByteBuffer.allocateDirect(verts.size * 4).order(ByteOrder.nativeOrder()).asFloatBuffer().put(verts)
        quadCoords.position(0)

        val uvs = floatArrayOf(0f, 1f, 1f, 1f, 0f, 0f, 1f, 0f)
        quadTexCoords = ByteBuffer.allocateDirect(uvs.size * 4).order(ByteOrder.nativeOrder()).asFloatBuffer().put(uvs)
        quadTexCoords.position(0)

        val vs = compileShader(
            GLES20.GL_VERTEX_SHADER,
            "attribute vec4 aPos; attribute vec2 aUv; varying vec2 vUv; void main() { gl_Position = aPos; vUv = aUv; }",
        )
        val fs = compileShader(
            GLES20.GL_FRAGMENT_SHADER,
            "#extension GL_OES_EGL_image_external : require\nprecision mediump float; varying vec2 vUv; uniform samplerExternalOES sTex; void main() { gl_FragColor = texture2D(sTex, vUv); }",
        )
        program = GLES20.glCreateProgram().also {
            GLES20.glAttachShader(it, vs)
            GLES20.glAttachShader(it, fs)
            GLES20.glLinkProgram(it)
        }
        posHandle = GLES20.glGetAttribLocation(program, "aPos")
        texHandle = GLES20.glGetAttribLocation(program, "aUv")
        samplerHandle = GLES20.glGetUniformLocation(program, "sTex")
    }

    fun draw(frame: Frame) {
        if (!uvInitialized || frame.hasDisplayGeometryChanged()) {
            uvInitialized = true
            frame.transformCoordinates2d(
                Coordinates2d.OPENGL_NORMALIZED_DEVICE_COORDINATES,
                quadCoords,
                Coordinates2d.TEXTURE_NORMALIZED,
                quadTexCoords,
            )
        }
        GLES20.glDisable(GLES20.GL_DEPTH_TEST)
        GLES20.glDepthMask(false)
        GLES20.glUseProgram(program)
        GLES20.glEnableVertexAttribArray(posHandle)
        GLES20.glEnableVertexAttribArray(texHandle)
        quadCoords.position(0)
        GLES20.glVertexAttribPointer(posHandle, 2, GLES20.GL_FLOAT, false, 0, quadCoords)
        quadTexCoords.position(0)
        GLES20.glVertexAttribPointer(texHandle, 2, GLES20.GL_FLOAT, false, 0, quadTexCoords)
        GLES20.glActiveTexture(GLES20.GL_TEXTURE0)
        GLES20.glBindTexture(GLES11Ext.GL_TEXTURE_EXTERNAL_OES, textureId)
        GLES20.glUniform1i(samplerHandle, 0)
        GLES20.glDrawArrays(GLES20.GL_TRIANGLE_STRIP, 0, 4)
        GLES20.glDisableVertexAttribArray(posHandle)
        GLES20.glDisableVertexAttribArray(texHandle)
        GLES20.glDepthMask(true)
        GLES20.glEnable(GLES20.GL_DEPTH_TEST)
    }
}

private class ShapeMesh(
    tris: FloatArray,
    triColors: FloatArray,
    lines: FloatArray,
) {
    val triCount: Int = tris.size / 3
    val lineCount: Int = lines.size / 3
    val faceVerts: FloatBuffer = toBuffer(tris)
    val faceColors: FloatBuffer = toBuffer(triColors)
    val edgeVerts: FloatBuffer = toBuffer(lines)
    val edgeColors: FloatBuffer

    init {
        val bambu = floatArrayOf(1f, 0.761f, 0.278f, 1f)
        val lc = FloatArray(lineCount * 4)
        for (i in 0 until lineCount) {
            for (c in 0..3) lc[i * 4 + c] = bambu[c]
        }
        edgeColors = toBuffer(lc)
    }

    private fun toBuffer(arr: FloatArray): FloatBuffer =
        ByteBuffer.allocateDirect(arr.size * 4).order(ByteOrder.nativeOrder()).asFloatBuffer().put(arr).apply {
            position(0)
        }
}

/**
 * Renders the 3D Nusantara ethnomathematics geometry matching the active mission
 * directly on top of the 12 cm ARCore marker pose.
 */
private class ArtifactMeshRenderer {
    private val program: Int
    private val posHandle: Int
    private val colorHandle: Int
    private val mvpHandle: Int
    private val meshes: Map<String, ShapeMesh>

    init {
        val vs = compileShader(
            GLES20.GL_VERTEX_SHADER,
            "uniform mat4 uMvp; attribute vec4 aPos; attribute vec4 aColor; varying vec4 vColor; void main() { gl_Position = uMvp * aPos; vColor = aColor; }",
        )
        val fs = compileShader(
            GLES20.GL_FRAGMENT_SHADER,
            "precision mediump float; varying vec4 vColor; void main() { gl_FragColor = vColor; }",
        )
        program = GLES20.glCreateProgram().also {
            GLES20.glAttachShader(it, vs)
            GLES20.glAttachShader(it, fs)
            GLES20.glLinkProgram(it)
        }
        posHandle = GLES20.glGetAttribLocation(program, "aPos")
        colorHandle = GLES20.glGetAttribLocation(program, "aColor")
        mvpHandle = GLES20.glGetUniformLocation(program, "uMvp")

        meshes = mapOf(
            "kampung_naga" to buildPrisma(),
            "pendopo_joglo" to buildLimas(),
            "candi_borobudur" to buildBalok(),
            "bedug_tabung" to buildTabung(),
        )
    }

    fun draw(mvp: FloatArray, topic: String) {
        val mesh = meshes[topic] ?: meshes.getValue("kampung_naga")
        GLES20.glEnable(GLES20.GL_DEPTH_TEST)
        GLES20.glDisable(GLES20.GL_CULL_FACE)
        GLES20.glEnable(GLES20.GL_BLEND)
        GLES20.glBlendFunc(GLES20.GL_SRC_ALPHA, GLES20.GL_ONE_MINUS_SRC_ALPHA)

        GLES20.glUseProgram(program)
        GLES20.glUniformMatrix4fv(mvpHandle, 1, false, mvp, 0)

        GLES20.glEnableVertexAttribArray(posHandle)
        GLES20.glEnableVertexAttribArray(colorHandle)

        mesh.faceVerts.position(0)
        mesh.faceColors.position(0)
        GLES20.glVertexAttribPointer(posHandle, 3, GLES20.GL_FLOAT, false, 0, mesh.faceVerts)
        GLES20.glVertexAttribPointer(colorHandle, 4, GLES20.GL_FLOAT, false, 0, mesh.faceColors)
        GLES20.glDrawArrays(GLES20.GL_TRIANGLES, 0, mesh.triCount)

        if (mesh.lineCount > 0) {
            GLES20.glLineWidth(4f)
            mesh.edgeVerts.position(0)
            mesh.edgeColors.position(0)
            GLES20.glVertexAttribPointer(posHandle, 3, GLES20.GL_FLOAT, false, 0, mesh.edgeVerts)
            GLES20.glVertexAttribPointer(colorHandle, 4, GLES20.GL_FLOAT, false, 0, mesh.edgeColors)
            GLES20.glDrawArrays(GLES20.GL_LINES, 0, mesh.lineCount)
        }

        GLES20.glDisableVertexAttribArray(posHandle)
        GLES20.glDisableVertexAttribArray(colorHandle)
        GLES20.glDisable(GLES20.GL_BLEND)
    }

    private fun repeatColor(c: FloatArray, verts: Int, out: MutableList<Float>) {
        repeat(verts) { for (v in c) out.add(v) }
    }

    private fun buildPrisma(): ShapeMesh {
        val hb = 0.06f; val h = 0.082f; val y0 = 0.002f; val hl = 0.10f
        val a = floatArrayOf(-hb, y0, -hl); val b = floatArrayOf(hb, y0, -hl); val c = floatArrayOf(0f, h, -hl)
        val d = floatArrayOf(-hb, y0, hl); val e = floatArrayOf(hb, y0, hl); val f = floatArrayOf(0f, h, hl)
        val tris = floatArrayOf(*a, *c, *b, *d, *e, *f, *a, *d, *f, *a, *f, *c, *c, *f, *e, *c, *e, *b)
        val cols = ArrayList<Float>(18 * 4)
        repeatColor(floatArrayOf(0.361f, 0.812f, 0.627f, 0.92f), 3, cols)
        repeatColor(floatArrayOf(0.498f, 0.890f, 0.710f, 0.92f), 3, cols)
        repeatColor(floatArrayOf(0.290f, 0.231f, 0.184f, 0.94f), 6, cols)
        repeatColor(floatArrayOf(0.227f, 0.180f, 0.141f, 0.94f), 6, cols)
        val lines = floatArrayOf(*a, *c, *c, *b, *b, *a, *d, *f, *f, *e, *e, *d, *a, *d, *b, *e, *c, *f)
        return ShapeMesh(tris, cols.toFloatArray(), lines)
    }

    private fun buildLimas(): ShapeMesh {
        val hb = 0.065f; val h = 0.065f; val y0 = 0.002f
        val p0 = floatArrayOf(-hb, y0, -hb); val p1 = floatArrayOf(hb, y0, -hb)
        val p2 = floatArrayOf(hb, y0, hb); val p3 = floatArrayOf(-hb, y0, hb)
        val apex = floatArrayOf(0f, h, 0f)
        val tris = floatArrayOf(*p3, *p2, *apex, *p1, *p0, *apex, *p0, *p3, *apex, *p2, *p1, *apex)
        val cols = ArrayList<Float>(12 * 4)
        repeatColor(floatArrayOf(1.0f, 0.761f, 0.278f, 0.94f), 3, cols)
        repeatColor(floatArrayOf(0.878f, 0.647f, 0.188f, 0.94f), 3, cols)
        repeatColor(floatArrayOf(0.290f, 0.231f, 0.184f, 0.94f), 3, cols)
        repeatColor(floatArrayOf(0.365f, 0.294f, 0.235f, 0.94f), 3, cols)
        val lines = floatArrayOf(*p0, *p1, *p1, *p2, *p2, *p3, *p3, *p0, *p0, *apex, *p1, *apex, *p2, *apex, *p3, *apex)
        return ShapeMesh(tris, cols.toFloatArray(), lines)
    }

    private fun buildBalok(): ShapeMesh {
        val x = 0.065f; val z = 0.045f; val y0 = 0.002f; val y1 = 0.058f
        val b0 = floatArrayOf(-x, y0, -z); val b1 = floatArrayOf(x, y0, -z)
        val b2 = floatArrayOf(x, y0, z); val b3 = floatArrayOf(-x, y0, z)
        val t0 = floatArrayOf(-x, y1, -z); val t1 = floatArrayOf(x, y1, -z)
        val t2 = floatArrayOf(x, y1, z); val t3 = floatArrayOf(-x, y1, z)
        val tris = floatArrayOf(
            *t0, *t1, *t2, *t0, *t2, *t3, // top
            *b3, *b2, *t2, *b3, *t2, *t3, // front
            *b1, *b0, *t0, *b1, *t0, *t1, // back
            *b0, *b3, *t3, *b0, *t3, *t0, // left
            *b2, *b1, *t1, *b2, *t1, *t2, // right
        )
        val cols = ArrayList<Float>(30 * 4)
        repeatColor(floatArrayOf(0.498f, 0.890f, 0.710f, 0.94f), 6, cols)
        repeatColor(floatArrayOf(0.290f, 0.231f, 0.184f, 0.94f), 6, cols)
        repeatColor(floatArrayOf(0.243f, 0.192f, 0.153f, 0.94f), 6, cols)
        repeatColor(floatArrayOf(0.420f, 0.349f, 0.286f, 0.94f), 6, cols)
        repeatColor(floatArrayOf(0.353f, 0.282f, 0.227f, 0.94f), 6, cols)
        val lines = floatArrayOf(
            *b0, *b1, *b1, *b2, *b2, *b3, *b3, *b0,
            *t0, *t1, *t1, *t2, *t2, *t3, *t3, *t0,
            *b0, *t0, *b1, *t1, *b2, *t2, *b3, *t3,
        )
        return ShapeMesh(tris, cols.toFloatArray(), lines)
    }

    private fun buildTabung(): ShapeMesh {
        val segs = 16; val r = 0.052f; val y0 = 0.002f; val y1 = 0.092f
        val tris = ArrayList<Float>(segs * 12 * 3)
        val cols = ArrayList<Float>(segs * 12 * 4)
        val lines = ArrayList<Float>(segs * 4 * 3)
        fun pushTri(a: FloatArray, b: FloatArray, c: FloatArray) {
            tris.add(a[0]); tris.add(a[1]); tris.add(a[2])
            tris.add(b[0]); tris.add(b[1]); tris.add(b[2])
            tris.add(c[0]); tris.add(c[1]); tris.add(c[2])
        }
        fun pushSeg(a: FloatArray, b: FloatArray) {
            lines.add(a[0]); lines.add(a[1]); lines.add(a[2])
            lines.add(b[0]); lines.add(b[1]); lines.add(b[2])
        }
        val cTop = floatArrayOf(0f, y1, 0f)
        val cBot = floatArrayOf(0f, y0, 0f)
        for (i in 0 until segs) {
            val a0 = (2.0 * PI * i / segs).toFloat()
            val a1 = (2.0 * PI * (i + 1) / segs).toFloat()
            val b0 = floatArrayOf(cos(a0) * r, y0, sin(a0) * r)
            val b1 = floatArrayOf(cos(a1) * r, y0, sin(a1) * r)
            val t0 = floatArrayOf(cos(a0) * r, y1, sin(a0) * r)
            val t1 = floatArrayOf(cos(a1) * r, y1, sin(a1) * r)
            // Top cap & bottom cap
            pushTri(cTop, t0, t1)
            pushTri(cBot, b1, b0)
            repeatColor(floatArrayOf(1.0f, 0.761f, 0.278f, 0.94f), 3, cols)
            repeatColor(floatArrayOf(0.878f, 0.647f, 0.188f, 0.94f), 3, cols)
            // Side wall quad
            pushTri(b0, b1, t1)
            pushTri(b0, t1, t0)
            val sideCol = if (i % 2 == 0) floatArrayOf(0.290f, 0.231f, 0.184f, 0.94f) else floatArrayOf(0.349f, 0.278f, 0.224f, 0.94f)
            repeatColor(sideCol, 6, cols)
            pushSeg(t0, t1)
            pushSeg(b0, b1)
        }
        return ShapeMesh(tris.toFloatArray(), cols.toFloatArray(), lines.toFloatArray())
    }
}

private fun compileShader(type: Int, code: String): Int {
    val shader = GLES20.glCreateShader(type)
    GLES20.glShaderSource(shader, code)
    GLES20.glCompileShader(shader)
    return shader
}
