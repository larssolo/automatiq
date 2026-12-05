package com.vibeactions.scheduler

import android.bluetooth.BluetoothDevice
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import androidx.core.content.IntentCompat
import com.vibeactions.BuildConfig
import com.vibeactions.data.repository.MacroRepository
import com.vibeactions.domain.model.TriggerType
import com.vibeactions.util.stateTriggerMatches
import dagger.hilt.android.AndroidEntryPoint
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import javax.inject.Inject

/**
 * Fires BLUETOOTH macros when a device connects or disconnects. Android still delivers
 * ACL_CONNECTED / ACL_DISCONNECTED to manifest receivers (they are on the implicit-broadcast
 * exception list), so this trigger needs no foreground service. On Android 12+ the broadcasts only
 * arrive once the user has granted "Nearby devices" (BLUETOOTH_CONNECT), which the editor asks for
 * when a device is chosen.
 *
 * The "full" build already watches Bluetooth in [TriggerMonitorService] together with charging and
 * Wi-Fi, so this receiver stands down there to avoid firing a macro twice.
 */
@AndroidEntryPoint
class BluetoothTriggerReceiver : BroadcastReceiver() {
    @Inject lateinit var repo: MacroRepository
    @Inject lateinit var firer: MacroFirer

    override fun onReceive(context: Context, intent: Intent) {
        if (BuildConfig.DEVICE_TRIGGERS) return
        val connected = when (intent.action) {
            BluetoothDevice.ACTION_ACL_CONNECTED -> true
            BluetoothDevice.ACTION_ACL_DISCONNECTED -> false
            else -> return
        }
        val device = IntentCompat.getParcelableExtra(
            intent, BluetoothDevice.EXTRA_DEVICE, BluetoothDevice::class.java
        )
        // Without BLUETOOTH_CONNECT the address is unreadable; then only "any device" macros match.
        val address = runCatching { device?.address }.getOrNull()
        val pending = goAsync()
        CoroutineScope(Dispatchers.IO).launch {
            try {
                repo.getEnabledByTrigger(TriggerType.BLUETOOTH).forEach { macro ->
                    if (stateTriggerMatches(macro.triggerTarget, macro.triggerOnConnect, address, connected)) {
                        firer.fire(macro.id, enforceOncePerDay = false)
                    }
                }
            } finally {
                pending.finish()
            }
        }
    }
}
