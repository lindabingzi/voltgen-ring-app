package jp.voltgen.voltgen_ring.ring

import android.Manifest
import android.annotation.SuppressLint
import android.app.Activity
import android.app.Application
import android.bluetooth.BluetoothAdapter
import android.bluetooth.BluetoothDevice
import android.bluetooth.BluetoothManager
import android.content.BroadcastReceiver
import android.bluetooth.le.ScanResult
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import com.oudmon.ble.base.bean.SleepDisplay
import com.oudmon.ble.base.bluetooth.BleAction
import com.oudmon.ble.base.bluetooth.BleOperateManager
import com.oudmon.ble.base.communication.CommandHandle
import com.oudmon.ble.base.communication.Constants
import com.oudmon.ble.base.communication.ICommandResponse
import com.oudmon.ble.base.communication.LargeDataHandler
import com.oudmon.ble.base.communication.entity.BleStepDetails
import com.oudmon.ble.base.communication.entity.StartEndTimeEntity
import com.oudmon.ble.base.communication.req.BaseReqCmd
import com.oudmon.ble.base.communication.req.BloodOxygenSettingReq
import com.oudmon.ble.base.communication.req.BpSettingReq
import com.oudmon.ble.base.communication.req.DeviceSupportReq
import com.oudmon.ble.base.communication.req.HeartRateSettingReq
import com.oudmon.ble.base.communication.req.HrvSettingReq
import com.oudmon.ble.base.communication.req.PressureSettingReq
import com.oudmon.ble.base.communication.req.SetTimeReq
import com.oudmon.ble.base.communication.req.SimpleKeyReq
import com.oudmon.ble.base.communication.rsp.BaseRspCmd
import com.oudmon.ble.base.communication.rsp.BatteryRsp
import com.oudmon.ble.base.communication.rsp.DeviceSupportFunctionRsp
import com.oudmon.ble.base.communication.rsp.HRVRsp
import com.oudmon.ble.base.communication.rsp.ReadHeartRateRsp
import com.oudmon.ble.base.communication.rsp.SetTimeRsp
import com.oudmon.ble.base.scan.BleScannerHelper
import com.oudmon.ble.base.scan.ScanRecord
import com.oudmon.ble.base.scan.ScanWrapperCallback
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Bridges the QC Wireless SDK (com.oudmon.ble) to Dart.
 *
 * Channel contract (see lib/ring/qc_ring_device.dart):
 *   methods  jp.voltgen/ring         requestPermission, scan, stopScan, connect{id},
 *                                    forget, boundId, battery, sleep{dayIndex},
 *                                    steps{dayIndex}, heartRate{dayIndex}, hrv{dayIndex},
 *                                    setMonitor{kind, enabled, intervalMinutes?}
 *   events   jp.voltgen/ring/events  {type: link|battery|scan|bluetooth, ...}
 *            scan carries services: advertised service UUIDs (Dart keeps rings only);
 *            bluetooth carries on: adapter on/off. scan fails with bluetooth_off.
 *
 * Sleep segments are sent raw ({start, end: unix seconds, type: SDK code});
 * Dart decodes the stage codes. Steps, heart rate and HRV are sent raw too
 * and decoded in lib/ring/vitals_codec.dart.
 *
 * Not verified on a real ring yet.
 */
@SuppressLint("MissingPermission")
object RingBridge {
    private const val CHANNEL = "jp.voltgen/ring"
    private const val PREFS = "ring"
    private const val KEY_BOUND = "bound_id"
    private const val PERMISSION_REQUEST = 4201
    private const val SCAN_TIMEOUT_MS = 15_000L

    /** Wait after service discovery before the first command (SDK guide 3.1). */
    private const val INIT_DELAY_MS = 600L
    private const val COMMAND_TIMEOUT_MS = 15_000L

    /**
     * How long one handshake command may stay unanswered. The SDK itself drops
     * a command after 15 s (BleOperateManager.getDefaultTimeoutMs, COMMAND) and
     * then never calls back, so this is a little longer.
     */
    private const val HANDSHAKE_STEP_MS = 16_000L

    private val main = Handler(Looper.getMainLooper())
    private lateinit var app: Application
    private var activity: Activity? = null
    private var events: EventChannel.EventSink? = null
    private var pendingPermission: MethodChannel.Result? = null
    private var ready = false
    private var deviceName: String? = null

    /** Counts handshakes; an answer or timer of an older one is ignored. */
    private var handshakeRun = 0
    private var handshakeTimer: Runnable? = null

    /**
     * How long to wait for the SDK's service-discovered broadcast after its
     * connected broadcast. The SDK sends connected from onServicesDiscovered
     * and service_discovered 1 s later (BleOperateManager.bleServiceDiscovered),
     * but skips it when the active address changed or an unbind started.
     * Same bound as one handshake step.
     */
    private const val DISCOVERY_WAIT_MS = HANDSHAKE_STEP_MS

    /** Address of the ring the SDK reports as linked. */
    private var linkedId: String? = null

    /**
     * The ring this app wants: set by connect, or by the first link the SDK
     * reports on its own (auto-reconnect of the bound ring). Link broadcasts
     * of any other device are late news of a ring let go and are ignored.
     */
    private var targetId: String? = null
    private val scanStop = Runnable { BleScannerHelper.getInstance().stopScan(app) }

    fun init(application: Application) {
        app = application
        ContextCompat.registerReceiver(
            application,
            RingReceiver(),
            BleAction.getIntentFilter(),
            ContextCompat.RECEIVER_NOT_EXPORTED,
        )
        BleOperateManager.getInstance(application)
        BleOperateManager.getInstance().init()
        // SDK default (BleBaseControl.DEFAULT_RECONNECT_FAILED_REMOVE_BOND) is
        // true: after its automatic reconnects (4 by default) fail, e.g. the
        // ring was out of range, it removes the system bond. Keep the bond;
        // forget (unBindDevice) is the only way the app drops it.
        BleOperateManager.getInstance().setReconnectFailedRemoveBond(false)
        ContextCompat.registerReceiver(
            application,
            object : BroadcastReceiver() {
                override fun onReceive(context: Context, intent: Intent) {
                    when (intent.getIntExtra(BluetoothAdapter.EXTRA_STATE, -1)) {
                        BluetoothAdapter.STATE_ON -> emitBluetooth(true)
                        BluetoothAdapter.STATE_OFF -> emitBluetooth(false)
                    }
                }
            },
            IntentFilter(BluetoothAdapter.ACTION_STATE_CHANGED),
            // System broadcasts still arrive at a receiver that is not exported.
            ContextCompat.RECEIVER_NOT_EXPORTED,
        )
    }

    private fun adapter(): BluetoothAdapter? =
        (app.getSystemService(Context.BLUETOOTH_SERVICE) as? BluetoothManager)?.adapter

    private fun emitBluetooth(on: Boolean) {
        main.post { emit(mapOf("type" to "bluetooth", "on" to on)) }
    }

    fun attach(activity: Activity, messenger: BinaryMessenger) {
        this.activity = activity
        MethodChannel(messenger, CHANNEL).setMethodCallHandler(::onCall)
        EventChannel(messenger, "$CHANNEL/events").setStreamHandler(
            object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, sink: EventChannel.EventSink) {
                    events = sink
                    adapter()?.let { emit(mapOf("type" to "bluetooth", "on" to it.isEnabled)) }
                    emitLink(
                        when {
                            ready -> "connected"
                            BleOperateManager.getInstance().isConnected -> "connecting"
                            else -> "disconnected"
                        }
                    )
                }

                override fun onCancel(arguments: Any?) {
                    events = null
                }
            },
        )
    }

    fun detach(activity: Activity) {
        if (this.activity === activity) this.activity = null
    }

    // region SDK callbacks

    /**
     * gatt_connected and gatt_disconnected carry the device (extra DEVICE,
     * QCBluetoothCallbackCloneReceiver.onReceive). BLE_NO_CALLBACK also lands
     * here as a disconnect with no device: a failure the SDK could not tie
     * to a device (BleBaseControl.publishGattFailureIfNeeded), taken as news
     * of the current link.
     */
    fun onLink(device: BluetoothDevice?, connected: Boolean) {
        main.post {
            val address = device?.address
            val target = targetId
            if (address != null && target != null && !address.equals(target, ignoreCase = true)) {
                return@post
            }
            if (connected && device != null) {
                targetId = address
                linkedId = device.address
                deviceName = device.name ?: deviceName
                saveBound(device.address)
                // Commands wait for onServiceDiscovered; it may never come.
                cancelHandshake()
                val run = handshakeRun
                val silent = Runnable { if (run == handshakeRun) giveUp() }
                handshakeTimer = silent
                main.postDelayed(silent, DISCOVERY_WAIT_MS)
                emitLink("connecting")
            } else {
                cancelHandshake()
                ready = false
                linkedId = null
                emitLink("disconnected")
            }
        }
    }

    fun onServiceDiscovered() {
        LargeDataHandler.getInstance().initEnable()
        main.post {
            cancelHandshake()
            val run = handshakeRun
            main.postDelayed({ if (run == handshakeRun) handshake(retry = true) }, INIT_DELAY_MS)
        }
    }

    /**
     * Lets a ring go that linked but never became ready, and reports
     * disconnected so the status does not stay on connecting. Main thread.
     *
     * disconnect() is BleBaseControl.disconnectDeviceKeepBond: it clears
     * isNeedReconnect, the reconnect and discovery timers and retry counts,
     * stops the SDK's scan and keeps the system bond (only a bond still in
     * progress is cancelled). The SDK does not retry on its own afterwards;
     * the next connect from Dart starts a new request.
     */
    private fun giveUp() {
        cancelHandshake()
        ready = false
        linkedId = null
        BleOperateManager.getInstance().disconnect()
        emitLink("disconnected")
    }

    /** Ends the wait of a handshake that is under way. Main thread. */
    private fun cancelHandshake() {
        handshakeRun++
        handshakeTimer?.let { main.removeCallbacks(it) }
        handshakeTimer = null
    }

    /**
     * Time sync, then capabilities, then bind ack, one at a time. Main thread.
     *
     * A command the ring does not answer never calls back, so each of the two
     * waits is timed. The first silence starts the handshake once more; the
     * second lets the ring go and reports disconnected, so the status does
     * not stay on connecting.
     */
    private fun handshake(retry: Boolean) {
        cancelHandshake()
        val run = handshakeRun
        val silent = Runnable {
            if (run != handshakeRun) return@Runnable
            if (retry) {
                handshake(retry = false)
            } else {
                giveUp()
            }
        }
        handshakeTimer = silent
        main.postDelayed(silent, HANDSHAKE_STEP_MS)
        val cmd = CommandHandle.getInstance()
        cmd.executeReqCmd(SetTimeReq(1), ICommandResponse<SetTimeRsp> {
            main.post {
                if (run != handshakeRun) return@post
                main.removeCallbacks(silent)
                main.postDelayed(silent, HANDSHAKE_STEP_MS)
                cmd.executeReqCmd(
                    DeviceSupportReq.getReadInstance(),
                    ICommandResponse<DeviceSupportFunctionRsp> { rsp ->
                        main.post {
                            if (run != handshakeRun) return@post
                            cancelHandshake()
                            if (rsp.supportBlePair) BleOperateManager.getInstance().bleCreateBond()
                            cmd.executeReqCmd(SimpleKeyReq(Constants.CMD_BIND_SUCCESS), null)
                            ready = true
                            emitLink("connected")
                        }
                    },
                )
            }
        })
    }

    // endregion

    private fun onCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "requestPermission" -> requestPermission(result)
            "scan" -> {
                if (adapter()?.isEnabled != true) {
                    result.error("bluetooth_off", "Bluetooth is off", null)
                    return
                }
                scan()
                result.success(null)
            }
            "stopScan" -> {
                main.removeCallbacks(scanStop)
                BleScannerHelper.getInstance().stopScan(app)
                result.success(null)
            }
            "connect" -> {
                val id = call.argument<String>("id")
                if (id.isNullOrEmpty()) {
                    result.error("bad_args", "id is required", null)
                    return
                }
                main.removeCallbacks(scanStop)
                BleScannerHelper.getInstance().stopScan(app)
                if (id.equals(linkedId, ignoreCase = true) &&
                    BleOperateManager.getInstance().isConnected
                ) {
                    // The SDK ignores a connect to the ring it already holds and
                    // sends no callback (BleBaseControl.shouldReuseSameDeviceConnectRequest),
                    // so Dart would wait on "connecting" for good. A handshake under
                    // way is left to finish: cancelling it here would leave the ring
                    // linked but never ready.
                    emitLink(if (ready) "connected" else "connecting")
                    result.success(null)
                    return
                }
                // Another ring may still be linked; its reads must not pass for this one.
                targetId = id
                // The old ring's own disconnect is ignored from now on (not
                // the target), so it must not stay linkedId: a connect back
                // to it would take the shortcut above and wait for good.
                linkedId = null
                cancelHandshake()
                ready = false
                emitLink("connecting")
                BleOperateManager.getInstance().connectDirectly(id)
                result.success(null)
            }
            "forget" -> {
                cancelHandshake()
                ready = false
                linkedId = null
                targetId = null
                deviceName = null
                BleOperateManager.getInstance().unBindDevice()
                prefs().edit().remove(KEY_BOUND).apply()
                emitLink("disconnected")
                result.success(null)
            }
            "boundId" -> result.success(prefs().getString(KEY_BOUND, null))
            "battery" -> withReady(result) { battery(result) }
            "sleep" -> withReady(result) { sleep(call.argument<Int>("dayIndex") ?: 0, result) }
            "steps" -> withReady(result) { steps(call.argument<Int>("dayIndex") ?: 0, result) }
            "heartRate" -> withReady(result) { heartRate(call.argument<Int>("dayIndex") ?: 0, result) }
            "hrv" -> withReady(result) { hrv(call.argument<Int>("dayIndex") ?: 0, result) }
            "setMonitor" -> withReady(result) { setMonitor(call, result) }
            else -> result.notImplemented()
        }
    }

    private inline fun withReady(result: MethodChannel.Result, block: () -> Unit) {
        if (!ready) {
            result.error("not_connected", "ring not ready", null)
            return
        }
        block()
    }

    /** Completes [result] once; a timeout reports an error instead of hanging Dart. */
    private class Once(private val result: MethodChannel.Result) {
        private var done = false
        private val timeout: Runnable = Runnable { error("timeout", "no response from ring") }

        init {
            main.postDelayed(timeout, COMMAND_TIMEOUT_MS)
        }

        fun success(value: Any?) {
            main.post { finish { result.success(value) } }
        }

        fun error(code: String, message: String) {
            main.post { finish { result.error(code, message, null) } }
        }

        private fun finish(reply: () -> Unit) {
            if (done) return
            done = true
            main.removeCallbacks(timeout)
            reply()
        }
    }

    private fun battery(result: MethodChannel.Result) {
        val once = Once(result)
        CommandHandle.getInstance().executeReqCmd(
            SimpleKeyReq(Constants.CMD_GET_DEVICE_ELECTRICITY_VALUE),
            ICommandResponse<BatteryRsp> { rsp ->
                once.success(rsp.batteryValue)
                main.post { emit(mapOf("type" to "battery", "value" to rsp.batteryValue)) }
            },
        )
    }

    private fun sleep(dayIndex: Int, result: MethodChannel.Result) {
        val once = Once(result)
        BleOperateManager.getInstance().getSleep(
            dayIndex,
            object : BleOperateManager.HealthDataCallback<SleepDisplay> {
                override fun onSuccess(data: SleepDisplay?) {
                    val list = data?.list.orEmpty().map {
                        mapOf("start" to it.sleepStart, "end" to it.sleepEnd, "type" to it.type)
                    }
                    once.success(list)
                }

                override fun onError(code: Int, message: String?) {
                    once.error("sleep_$code", message ?: "sleep read failed")
                }
            },
        )
    }

    /** 15-minute slots of one day (dayIndex 0..6). An empty list is a day without data. */
    private fun steps(dayIndex: Int, result: MethodChannel.Result) {
        val once = Once(result)
        BleOperateManager.getInstance().getStepDetail(
            dayIndex,
            object : BleOperateManager.HealthDataCallback<List<BleStepDetails>> {
                override fun onSuccess(data: List<BleStepDetails>?) {
                    val list = data.orEmpty().map {
                        mapOf(
                            "year" to it.year,
                            "month" to it.month,
                            "day" to it.day,
                            "timeIndex" to it.timeIndex,
                            "steps" to it.walkSteps,
                            "calorie" to it.calorie,
                            "distance" to it.distance,
                        )
                    }
                    once.success(list)
                }

                override fun onError(code: Int, message: String?) {
                    once.error("steps_$code", message ?: "steps read failed")
                }
            },
        )
    }

    /** Scheduled heart rate of one day: one value per slot from midnight, interval in minutes. */
    private fun heartRate(dayIndex: Int, result: MethodChannel.Result) {
        val once = Once(result)
        BleOperateManager.getInstance().getHeartRate(
            dayIndex,
            object : BleOperateManager.HealthDataCallback<ReadHeartRateRsp> {
                override fun onSuccess(data: ReadHeartRateRsp?) {
                    once.success(
                        mapOf(
                            "interval" to (data?.interval ?: 0),
                            "utc" to (data?.getmUtcTime() ?: 0),
                            "values" to data?.array.orEmpty().toList(),
                        )
                    )
                }

                override fun onError(code: Int, message: String?) {
                    once.error("heart_rate_$code", message ?: "heart rate read failed")
                }
            },
        )
    }

    /** HRV of one day in ms on the SDK's 5-minute grid; interval is the ring's own spacing. */
    private fun hrv(dayIndex: Int, result: MethodChannel.Result) {
        val once = Once(result)
        BleOperateManager.getInstance().getHrv(
            dayIndex,
            object : BleOperateManager.HealthDataCallback<HRVRsp> {
                override fun onSuccess(data: HRVRsp?) {
                    once.success(
                        mapOf(
                            "interval" to (data?.range ?: 0),
                            "values" to data?.array.orEmpty().toList(),
                        )
                    )
                }

                override fun onError(code: Int, message: String?) {
                    once.error("hrv_$code", message ?: "hrv read failed")
                }
            },
        )
    }

    /**
     * Switches one scheduled measurement. Heart rate and blood pressure carry an
     * interval in minutes (one byte); SpO2, HRV and stress only switch. Blood
     * pressure is set for the whole day. The ring's answer to a write carries no
     * values (MixtureRsp reads them for a read only), only whether it accepted.
     */
    private fun setMonitor(call: MethodCall, result: MethodChannel.Result) {
        val kind = call.argument<String>("kind")
        val enabled = call.argument<Boolean>("enabled")
        val minutes = call.argument<Int>("intervalMinutes")
        if (kind == null || enabled == null) {
            result.error("bad_args", "kind and enabled are required", null)
            return
        }
        val timed = kind == "heartRate" || kind == "bp"
        if (timed && (minutes == null || minutes < 1 || minutes > 255)) {
            result.error("bad_args", "intervalMinutes must be 1 to 255", null)
            return
        }
        val req: BaseReqCmd = when (kind) {
            "heartRate" -> HeartRateSettingReq.getWriteInstance(enabled, minutes ?: 0)
            "spo2" -> BloodOxygenSettingReq.getWriteInstance(enabled)
            "hrv" -> HrvSettingReq.getWriteInstance(enabled)
            "stress" -> PressureSettingReq.getWriteInstance(enabled)
            "bp" -> BpSettingReq.getWriteInstance(enabled, StartEndTimeEntity(0, 0, 23, 59), minutes ?: 0)
            else -> {
                result.error("unsupported", "no ring setting for $kind", null)
                return
            }
        }
        val once = Once(result)
        CommandHandle.getInstance().executeReqCmd(
            req,
            ICommandResponse<BaseRspCmd> { rsp ->
                if (rsp.getStatus() == BaseRspCmd.RESULT_OK) {
                    once.success(null)
                } else {
                    once.error("refused", "ring refused $kind")
                }
            },
        )
    }

    private fun scan() {
        BleScannerHelper.getInstance().scanDevice(app, null, object : ScanWrapperCallback {
            override fun onStart() {}
            override fun onStop() {}
            override fun onScanFailed(errorCode: Int) {}
            override fun onParsedData(device: BluetoothDevice?, scanRecord: ScanRecord?) {}
            override fun onBatchScanResults(results: MutableList<ScanResult>?) {}

            override fun onLeScan(device: BluetoothDevice?, rssi: Int, scanRecord: ByteArray?) {
                val name = device?.name
                if (device == null || name.isNullOrEmpty()) return
                // Bonded devices the SDK adds to the results come without a record.
                val services = scanRecord?.let {
                    runCatching { ScanRecord.parseFromBytes(it)?.serviceUuids }.getOrNull()
                }.orEmpty().map { it.toString() }
                main.post {
                    emit(
                        mapOf(
                            "type" to "scan",
                            "id" to device.address,
                            "name" to name,
                            "rssi" to rssi,
                            "services" to services,
                        )
                    )
                }
            }
        })
        // One timer only: an older scan's timer must not stop this scan.
        main.removeCallbacks(scanStop)
        main.postDelayed(scanStop, SCAN_TIMEOUT_MS)
    }

    private fun requiredPermissions(): Array<String> =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            arrayOf(Manifest.permission.BLUETOOTH_SCAN, Manifest.permission.BLUETOOTH_CONNECT)
        } else {
            arrayOf(Manifest.permission.ACCESS_FINE_LOCATION)
        }

    private fun requestPermission(result: MethodChannel.Result) {
        val missing = requiredPermissions().filter {
            ContextCompat.checkSelfPermission(app, it) != PackageManager.PERMISSION_GRANTED
        }
        if (missing.isEmpty()) {
            result.success(true)
            return
        }
        val a = activity
        if (a == null) {
            result.success(false)
            return
        }
        pendingPermission?.success(false)
        pendingPermission = result
        ActivityCompat.requestPermissions(a, missing.toTypedArray(), PERMISSION_REQUEST)
    }

    fun onPermissionResult(requestCode: Int, grants: IntArray) {
        if (requestCode != PERMISSION_REQUEST) return
        val ok = grants.isNotEmpty() && grants.all { it == PackageManager.PERMISSION_GRANTED }
        pendingPermission?.success(ok)
        pendingPermission = null
    }

    private fun emitLink(link: String) {
        emit(mapOf("type" to "link", "link" to link, "name" to deviceName))
    }

    private fun emit(event: Map<String, Any?>) {
        events?.success(event)
    }

    private fun prefs() = app.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    private fun saveBound(id: String) {
        prefs().edit().putString(KEY_BOUND, id).apply()
    }
}
