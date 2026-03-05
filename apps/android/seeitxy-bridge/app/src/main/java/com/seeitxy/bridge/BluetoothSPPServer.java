package com.seeitxy.bridge;

import android.bluetooth.BluetoothAdapter;
import android.bluetooth.BluetoothServerSocket;
import android.bluetooth.BluetoothSocket;
import android.content.Context;
import android.util.Log;

import org.json.JSONObject;

import java.io.DataInputStream;
import java.io.DataOutputStream;
import java.io.IOException;
import java.nio.ByteBuffer;
import java.nio.ByteOrder;
import java.util.UUID;
import java.util.zip.CRC32;

/**
 * Bluetooth SPP (RFCOMM) server for receiving commands from the iOS companion app.
 *
 * Protocol:
 * - Phone → Glasses: JSON commands (UTF-8)
 *   {"cmd":"capture_photo"}
 *   {"cmd":"start_livekit","url":"wss://...","token":"eyJ..."}
 *   {"cmd":"stop_livekit"}
 *   {"cmd":"status"}
 *
 * - Glasses → Phone: Binary photo transfer
 *   [0xBD][type:1][seq:2][size:4][jpeg_data][crc:2]
 *   type: 0x01 = photo, 0x02 = status
 *
 * - Glasses → Phone: JSON status responses
 *   {"battery":75,"streaming":true,"camera":"available"}
 */
public class BluetoothSPPServer {

    private static final String TAG = "SeeitXYBridge.SPP";

    // Standard SPP UUID
    private static final UUID SPP_UUID = UUID.fromString("00001101-0000-1000-8000-00805F9B34FB");
    private static final String SERVICE_NAME = "SeeitXYBridge";

    // Binary protocol constants
    private static final byte HEADER_BYTE = (byte) 0xBD;
    private static final byte TYPE_PHOTO = 0x01;
    private static final byte TYPE_STATUS = 0x02;

    private final BridgeMainService service;
    private BluetoothServerSocket serverSocket;
    private BluetoothSocket clientSocket;
    private DataOutputStream outputStream;
    private Thread acceptThread;
    private Thread readThread;
    private volatile boolean running = false;
    private int sequenceNumber = 0;

    public interface PhotoCallback {
        void onPhotoReady(byte[] jpegData);
        void onPhotoError(String error);
    }

    public BluetoothSPPServer(BridgeMainService service) {
        this.service = service;
    }

    public void start() {
        running = true;
        acceptThread = new Thread(this::acceptLoop, "SPP-Accept");
        acceptThread.start();
        Log.i(TAG, "SPP server started");
    }

    public void stop() {
        running = false;
        closeClient();
        try {
            if (serverSocket != null) serverSocket.close();
        } catch (IOException e) {
            Log.e(TAG, "Error closing server socket", e);
        }
        Log.i(TAG, "SPP server stopped");
    }

    private void acceptLoop() {
        BluetoothAdapter adapter = BluetoothAdapter.getDefaultAdapter();
        if (adapter == null) {
            Log.e(TAG, "Bluetooth not available");
            return;
        }

        while (running) {
            try {
                serverSocket = adapter.listenUsingRfcommWithServiceRecord(SERVICE_NAME, SPP_UUID);
                Log.i(TAG, "Waiting for phone connection...");
                clientSocket = serverSocket.accept();  // Blocks until connection
                Log.i(TAG, "Phone connected: " + clientSocket.getRemoteDevice().getName());

                outputStream = new DataOutputStream(clientSocket.getOutputStream());

                // Start reading commands
                readThread = new Thread(this::readLoop, "SPP-Read");
                readThread.start();

                // Wait for read thread to finish (client disconnected)
                readThread.join();

            } catch (IOException | InterruptedException e) {
                if (running) {
                    Log.e(TAG, "SPP accept error", e);
                    try { Thread.sleep(2000); } catch (InterruptedException ie) { break; }
                }
            } finally {
                closeClient();
                try { if (serverSocket != null) serverSocket.close(); } catch (IOException ignored) {}
            }
        }
    }

    private void readLoop() {
        try {
            DataInputStream input = new DataInputStream(clientSocket.getInputStream());
            byte[] buffer = new byte[4096];

            while (running && clientSocket.isConnected()) {
                int bytesRead = input.read(buffer);
                if (bytesRead == -1) break;

                String json = new String(buffer, 0, bytesRead, "UTF-8").trim();
                Log.d(TAG, "Received: " + json);
                handleCommand(json);
            }
        } catch (IOException e) {
            if (running) Log.w(TAG, "Client disconnected: " + e.getMessage());
        }
    }

    private void handleCommand(String jsonStr) {
        try {
            JSONObject cmd = new JSONObject(jsonStr);
            String command = cmd.optString("cmd", "");

            switch (command) {
                case "capture_photo":
                    service.handleCapturePhoto(new PhotoCallback() {
                        @Override
                        public void onPhotoReady(byte[] jpegData) {
                            sendPhotoData(jpegData);
                        }
                        @Override
                        public void onPhotoError(String error) {
                            sendStatusResponse("error", error);
                        }
                    });
                    break;

                case "start_livekit":
                    String url = cmd.optString("url", "");
                    String token = cmd.optString("token", "");
                    if (!url.isEmpty() && !token.isEmpty()) {
                        service.handleStartLiveKit(url, token);
                        sendStatusResponse("ok", "LiveKit started");
                    } else {
                        sendStatusResponse("error", "Missing url or token");
                    }
                    break;

                case "stop_livekit":
                    service.handleStopLiveKit();
                    sendStatusResponse("ok", "LiveKit stopped");
                    break;

                case "status":
                    sendStatusResponse("ok", "running");
                    break;

                default:
                    Log.w(TAG, "Unknown command: " + command);
                    sendStatusResponse("error", "Unknown command: " + command);
            }
        } catch (Exception e) {
            Log.e(TAG, "Error parsing command", e);
        }
    }

    /**
     * Send photo data using binary protocol:
     * [0xBD][type:1][seq:2][size:4][jpeg_data][crc:2]
     */
    private void sendPhotoData(byte[] jpegData) {
        if (outputStream == null) return;

        try {
            sequenceNumber++;
            ByteBuffer header = ByteBuffer.allocate(8).order(ByteOrder.BIG_ENDIAN);
            header.put(HEADER_BYTE);
            header.put(TYPE_PHOTO);
            header.putShort((short) sequenceNumber);
            header.putInt(jpegData.length);

            CRC32 crc = new CRC32();
            crc.update(jpegData);
            short crcValue = (short) (crc.getValue() & 0xFFFF);

            synchronized (outputStream) {
                outputStream.write(header.array());
                outputStream.write(jpegData);
                outputStream.writeShort(crcValue);
                outputStream.flush();
            }

            Log.i(TAG, "Sent photo: " + jpegData.length + " bytes, seq=" + sequenceNumber);

        } catch (IOException e) {
            Log.e(TAG, "Error sending photo", e);
        }
    }

    private void sendStatusResponse(String status, String message) {
        if (outputStream == null) return;

        try {
            JSONObject response = new JSONObject();
            response.put("status", status);
            response.put("message", message);

            byte[] data = response.toString().getBytes("UTF-8");

            synchronized (outputStream) {
                outputStream.write(data);
                outputStream.write('\n');
                outputStream.flush();
            }
        } catch (Exception e) {
            Log.e(TAG, "Error sending status", e);
        }
    }

    private void closeClient() {
        try { if (outputStream != null) outputStream.close(); } catch (IOException ignored) {}
        try { if (clientSocket != null) clientSocket.close(); } catch (IOException ignored) {}
        outputStream = null;
        clientSocket = null;
    }
}
