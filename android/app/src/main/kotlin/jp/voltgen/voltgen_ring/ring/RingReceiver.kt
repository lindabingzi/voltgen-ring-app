package jp.voltgen.voltgen_ring.ring

import android.bluetooth.BluetoothDevice
import com.oudmon.ble.base.bluetooth.QCBluetoothCallbackCloneReceiver

/** SDK callbacks arrive as app-scoped broadcasts; forward them to the bridge. */
class RingReceiver : QCBluetoothCallbackCloneReceiver() {
    override fun connectStatue(device: BluetoothDevice?, connected: Boolean) {
        RingBridge.onLink(device, connected)
    }

    override fun onServiceDiscovered() {
        RingBridge.onServiceDiscovered()
    }
}
