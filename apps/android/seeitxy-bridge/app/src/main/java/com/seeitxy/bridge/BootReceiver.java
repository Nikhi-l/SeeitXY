package com.seeitxy.bridge;

import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.os.Build;
import android.util.Log;

/**
 * Auto-starts BridgeMainService when the K900Plus glasses boot up.
 * Ensures the BT SPP server is always available for phone connections.
 */
public class BootReceiver extends BroadcastReceiver {

    private static final String TAG = "SeeitXYBridge.Boot";

    @Override
    public void onReceive(Context context, Intent intent) {
        String action = intent.getAction();
        if (Intent.ACTION_BOOT_COMPLETED.equals(action) ||
            Intent.ACTION_LOCKED_BOOT_COMPLETED.equals(action)) {

            Log.i(TAG, "Boot completed — starting BridgeMainService");

            Intent serviceIntent = new Intent(context, BridgeMainService.class);
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(serviceIntent);
            } else {
                context.startService(serviceIntent);
            }
        }
    }
}
