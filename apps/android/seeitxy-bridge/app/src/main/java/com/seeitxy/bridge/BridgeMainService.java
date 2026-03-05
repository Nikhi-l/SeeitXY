package com.seeitxy.bridge;

import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.Service;
import android.content.Intent;
import android.os.Build;
import android.os.IBinder;
import android.util.Log;

/**
 * SeeitXY Bridge — main foreground service running on K900Plus glasses.
 *
 * Orchestrates:
 * 1. BluetoothSPPServer — RFCOMM server for phone commands + photo transfer
 * 2. PhotoCaptureManager — Camera2 instant JPEG capture
 * 3. LiveKitVideoPublisher — Joins LiveKit room, publishes camera as video track
 *
 * Commands from phone arrive via BT SPP JSON:
 * - {"cmd":"capture_photo"} → capture JPEG, send back via SPP
 * - {"cmd":"start_livekit","url":"wss://...","token":"eyJ..."} → join room, publish video
 * - {"cmd":"stop_livekit"} → leave room, stop publishing
 * - {"cmd":"wifi_connect","ssid":"...","password":"..."} → connect to WiFi
 * - {"cmd":"status"} → return battery, streaming state, camera availability
 */
public class BridgeMainService extends Service {

    private static final String TAG = "SeeitXYBridge";
    private static final String CHANNEL_ID = "seeitxy_bridge_channel";
    private static final int NOTIFICATION_ID = 1;

    private BluetoothSPPServer sppServer;
    private PhotoCaptureManager photoCaptureManager;
    private LiveKitVideoPublisher liveKitPublisher;

    @Override
    public void onCreate() {
        super.onCreate();
        Log.i(TAG, "BridgeMainService created");

        createNotificationChannel();
        startForeground(NOTIFICATION_ID, buildNotification("SeeitXY Bridge running"));

        // Initialize sub-components
        sppServer = new BluetoothSPPServer(this);
        photoCaptureManager = new PhotoCaptureManager(this);
        liveKitPublisher = new LiveKitVideoPublisher(this);

        // Start BT SPP server to listen for phone connections
        sppServer.start();
    }

    @Override
    public int onStartCommand(Intent intent, int flags, int startId) {
        Log.i(TAG, "BridgeMainService started");
        return START_STICKY;
    }

    @Override
    public void onDestroy() {
        Log.i(TAG, "BridgeMainService destroyed");
        if (sppServer != null) sppServer.stop();
        if (liveKitPublisher != null) liveKitPublisher.stopPublishing();
        if (photoCaptureManager != null) photoCaptureManager.release();
        super.onDestroy();
    }

    @Override
    public IBinder onBind(Intent intent) {
        return null;
    }

    // MARK: - Command Handlers (called by BluetoothSPPServer)

    /**
     * Capture a single JPEG photo and return the bytes.
     */
    public void handleCapturePhoto(final BluetoothSPPServer.PhotoCallback callback) {
        Log.i(TAG, "Handling capture_photo command");
        photoCaptureManager.capturePhoto(new PhotoCaptureManager.CaptureCallback() {
            @Override
            public void onCaptured(byte[] jpegData) {
                Log.i(TAG, "Photo captured: " + jpegData.length + " bytes");
                callback.onPhotoReady(jpegData);
            }

            @Override
            public void onError(String error) {
                Log.e(TAG, "Photo capture failed: " + error);
                callback.onPhotoError(error);
            }
        });
    }

    /**
     * Join a LiveKit room and start publishing the camera as a video track.
     */
    public void handleStartLiveKit(String url, String token) {
        Log.i(TAG, "Handling start_livekit command");
        liveKitPublisher.startPublishing(url, token);
        updateNotification("Streaming to LiveKit");
    }

    /**
     * Stop LiveKit video publishing and leave the room.
     */
    public void handleStopLiveKit() {
        Log.i(TAG, "Handling stop_livekit command");
        liveKitPublisher.stopPublishing();
        updateNotification("SeeitXY Bridge running");
    }

    // MARK: - Notification

    private void createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            NotificationChannel channel = new NotificationChannel(
                CHANNEL_ID,
                "SeeitXY Bridge",
                NotificationManager.IMPORTANCE_LOW
            );
            channel.setDescription("SeeitXY Bridge service for smart glasses camera and BT SPP");
            NotificationManager nm = getSystemService(NotificationManager.class);
            if (nm != null) nm.createNotificationChannel(channel);
        }
    }

    private Notification buildNotification(String text) {
        Notification.Builder builder;
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            builder = new Notification.Builder(this, CHANNEL_ID);
        } else {
            builder = new Notification.Builder(this);
        }
        return builder
            .setContentTitle("SeeitXY Bridge")
            .setContentText(text)
            .setSmallIcon(android.R.drawable.ic_menu_camera)
            .setOngoing(true)
            .build();
    }

    private void updateNotification(String text) {
        NotificationManager nm = getSystemService(NotificationManager.class);
        if (nm != null) {
            nm.notify(NOTIFICATION_ID, buildNotification(text));
        }
    }
}
