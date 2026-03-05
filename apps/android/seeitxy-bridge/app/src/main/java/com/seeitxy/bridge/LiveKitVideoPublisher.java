package com.seeitxy.bridge;

import android.content.Context;
import android.util.Log;

import io.livekit.android.LiveKit;
import io.livekit.android.room.Room;
import io.livekit.android.room.participant.LocalParticipant;

/**
 * LiveKit video publisher — joins a LiveKit room and publishes the glasses camera
 * as a video-only track. No audio from glasses (phone handles all audio I/O).
 *
 * The agent's Gemini RealtimeModel with video_input=True automatically receives
 * this video track for real-time visual understanding.
 *
 * Token management: Phone generates a LiveKit token for the glasses participant
 * (identity: "glasses") and sends it via BT SPP:
 *   {"cmd":"start_livekit","url":"wss://...","token":"eyJ..."}
 *
 * Camera resolution: 720p (configurable), hardware encoding.
 * FPS: Configurable (1fps idle → higher when active, managed by agent/phone).
 */
public class LiveKitVideoPublisher {

    private static final String TAG = "SeeitXYBridge.LiveKit";

    private final Context context;
    private Room room;
    private volatile boolean isPublishing = false;

    public LiveKitVideoPublisher(Context context) {
        this.context = context;
    }

    /**
     * Join a LiveKit room and publish the glasses camera as a video track.
     *
     * @param livekitUrl The LiveKit server URL (e.g., "wss://rutx-f25gela4.livekit.cloud")
     * @param token      JWT token for the "glasses" participant identity
     */
    public void startPublishing(String livekitUrl, String token) {
        if (isPublishing) {
            Log.w(TAG, "Already publishing — stopping first");
            stopPublishing();
        }

        Log.i(TAG, "Connecting to LiveKit room...");

        try {
            // Create and connect to room
            room = LiveKit.create(context);

            // Connect using the provided token
            // The token encodes: room name, identity ("glasses"), permissions
            room.connect(livekitUrl, token);

            // Get local participant
            LocalParticipant localParticipant = room.getLocalParticipant();
            if (localParticipant == null) {
                Log.e(TAG, "Local participant is null after connect");
                return;
            }

            // Publish camera as video track (VIDEO ONLY — no audio from glasses)
            localParticipant.setCameraEnabled(true);
            localParticipant.setMicrophoneEnabled(false);

            isPublishing = true;
            Log.i(TAG, "Camera video track published to LiveKit room");

        } catch (Exception e) {
            Log.e(TAG, "Failed to start LiveKit publishing", e);
            isPublishing = false;
        }
    }

    /**
     * Stop publishing and disconnect from the LiveKit room.
     */
    public void stopPublishing() {
        if (room != null) {
            try {
                LocalParticipant localParticipant = room.getLocalParticipant();
                if (localParticipant != null) {
                    localParticipant.setCameraEnabled(false);
                }
                room.disconnect();
                Log.i(TAG, "Disconnected from LiveKit room");
            } catch (Exception e) {
                Log.e(TAG, "Error disconnecting from LiveKit", e);
            }
            room = null;
        }
        isPublishing = false;
    }

    /**
     * Whether the publisher is currently streaming video.
     */
    public boolean isPublishing() {
        return isPublishing;
    }
}
