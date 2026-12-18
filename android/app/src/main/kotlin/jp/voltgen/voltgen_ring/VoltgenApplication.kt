package jp.voltgen.voltgen_ring

import android.app.Application
import jp.voltgen.voltgen_ring.ring.RingBridge

class VoltgenApplication : Application() {
    override fun onCreate() {
        super.onCreate()
        // The SDK needs its receiver registered and init() called from
        // Application.onCreate, before any activity talks to the ring.
        RingBridge.init(this)
    }
}
