package com.seeitxy.bridge;

import android.Manifest;
import android.content.Context;
import android.content.pm.PackageManager;
import android.graphics.ImageFormat;
import android.hardware.camera2.CameraAccessException;
import android.hardware.camera2.CameraCaptureSession;
import android.hardware.camera2.CameraCharacteristics;
import android.hardware.camera2.CameraDevice;
import android.hardware.camera2.CameraManager;
import android.hardware.camera2.CaptureRequest;
import android.media.Image;
import android.media.ImageReader;
import android.os.Handler;
import android.os.HandlerThread;
import android.util.Log;

import androidx.annotation.NonNull;
import androidx.core.content.ContextCompat;

import java.nio.ByteBuffer;
import java.util.Collections;

/**
 * Camera2-based instant JPEG capture for K900Plus glasses.
 *
 * Opens camera device 0, captures a single JPEG at 1280x720,
 * returns byte[] via callback, then releases the camera.
 *
 * Target: <500ms from request to JPEG bytes.
 * Photo size: <200KB (quality 70%).
 *
 * Camera sharing with LiveKit:
 * - If LiveKit is NOT streaming: opens/closes camera directly
 * - If LiveKit IS streaming: should pause LiveKit track, capture, resume
 *   (TODO: implement frame extraction from LiveKit video track)
 */
public class PhotoCaptureManager {

    private static final String TAG = "SeeitXYBridge.Photo";
    private static final int IMAGE_WIDTH = 1280;
    private static final int IMAGE_HEIGHT = 720;

    private final Context context;
    private final CameraManager cameraManager;
    private HandlerThread handlerThread;
    private Handler handler;
    private CameraDevice cameraDevice;
    private CaptureCallback pendingCallback;
    private volatile boolean isBusy = false;

    public interface CaptureCallback {
        void onCaptured(byte[] jpegData);
        void onError(String error);
    }

    public PhotoCaptureManager(Context context) {
        this.context = context;
        this.cameraManager = (CameraManager) context.getSystemService(Context.CAMERA_SERVICE);

        handlerThread = new HandlerThread("CameraThread");
        handlerThread.start();
        handler = new Handler(handlerThread.getLooper());
    }

    /**
     * Capture a single JPEG photo. Non-blocking — result delivered via callback.
     */
    public void capturePhoto(CaptureCallback callback) {
        if (isBusy) {
            callback.onError("Camera is busy");
            return;
        }
        isBusy = true;
        pendingCallback = callback;

        handler.post(() -> {
            try {
                openCameraAndCapture();
            } catch (Exception e) {
                Log.e(TAG, "Capture failed", e);
                deliverError("Camera error: " + e.getMessage());
            }
        });
    }

    public void release() {
        closeCamera();
        if (handlerThread != null) {
            handlerThread.quitSafely();
            try { handlerThread.join(); } catch (InterruptedException ignored) {}
        }
    }

    private void openCameraAndCapture() throws CameraAccessException {
        if (ContextCompat.checkSelfPermission(context, Manifest.permission.CAMERA)
                != PackageManager.PERMISSION_GRANTED) {
            deliverError("Camera permission not granted");
            return;
        }

        String cameraId = findBackCamera();
        if (cameraId == null) {
            deliverError("No camera found");
            return;
        }

        Log.d(TAG, "Opening camera: " + cameraId);
        cameraManager.openCamera(cameraId, new CameraDevice.StateCallback() {
            @Override
            public void onOpened(@NonNull CameraDevice camera) {
                cameraDevice = camera;
                try {
                    createCaptureSession();
                } catch (CameraAccessException e) {
                    deliverError("Session error: " + e.getMessage());
                }
            }

            @Override
            public void onDisconnected(@NonNull CameraDevice camera) {
                camera.close();
                cameraDevice = null;
                deliverError("Camera disconnected");
            }

            @Override
            public void onError(@NonNull CameraDevice camera, int error) {
                camera.close();
                cameraDevice = null;
                deliverError("Camera error code: " + error);
            }
        }, handler);
    }

    private void createCaptureSession() throws CameraAccessException {
        ImageReader imageReader = ImageReader.newInstance(IMAGE_WIDTH, IMAGE_HEIGHT, ImageFormat.JPEG, 1);

        imageReader.setOnImageAvailableListener(reader -> {
            Image image = reader.acquireLatestImage();
            if (image != null) {
                ByteBuffer buffer = image.getPlanes()[0].getBuffer();
                byte[] jpegData = new byte[buffer.remaining()];
                buffer.get(jpegData);
                image.close();

                Log.i(TAG, "Captured JPEG: " + jpegData.length + " bytes");
                deliverSuccess(jpegData);
            } else {
                deliverError("No image available");
            }

            // Release camera after capture
            closeCamera();
        }, handler);

        cameraDevice.createCaptureSession(
            Collections.singletonList(imageReader.getSurface()),
            new CameraCaptureSession.StateCallback() {
                @Override
                public void onConfigured(@NonNull CameraCaptureSession session) {
                    try {
                        CaptureRequest.Builder builder = cameraDevice.createCaptureRequest(
                            CameraDevice.TEMPLATE_STILL_CAPTURE);
                        builder.addTarget(imageReader.getSurface());
                        builder.set(CaptureRequest.JPEG_QUALITY, (byte) 70);
                        builder.set(CaptureRequest.CONTROL_AF_MODE,
                            CaptureRequest.CONTROL_AF_MODE_CONTINUOUS_PICTURE);

                        session.capture(builder.build(), null, handler);
                        Log.d(TAG, "Capture request submitted");
                    } catch (CameraAccessException e) {
                        deliverError("Capture request failed: " + e.getMessage());
                    }
                }

                @Override
                public void onConfigureFailed(@NonNull CameraCaptureSession session) {
                    deliverError("Camera session configuration failed");
                }
            },
            handler
        );
    }

    private String findBackCamera() {
        try {
            for (String id : cameraManager.getCameraIdList()) {
                CameraCharacteristics chars = cameraManager.getCameraCharacteristics(id);
                Integer facing = chars.get(CameraCharacteristics.LENS_FACING);
                // K900Plus has one camera — device 0
                if (facing != null && facing == CameraCharacteristics.LENS_FACING_BACK) {
                    return id;
                }
            }
            // Fallback: return first available camera
            String[] ids = cameraManager.getCameraIdList();
            return ids.length > 0 ? ids[0] : null;
        } catch (CameraAccessException e) {
            Log.e(TAG, "Error finding camera", e);
            return null;
        }
    }

    private void closeCamera() {
        if (cameraDevice != null) {
            cameraDevice.close();
            cameraDevice = null;
        }
    }

    private void deliverSuccess(byte[] data) {
        isBusy = false;
        CaptureCallback cb = pendingCallback;
        pendingCallback = null;
        if (cb != null) cb.onCaptured(data);
    }

    private void deliverError(String error) {
        isBusy = false;
        CaptureCallback cb = pendingCallback;
        pendingCallback = null;
        if (cb != null) cb.onError(error);
    }
}
