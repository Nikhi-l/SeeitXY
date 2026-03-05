# SeeitXY

**AI Voice Companion for XY K900 Smart Glasses**

Smart glasses with real-time AI vision and voice. Camera streams directly to Gemini via LiveKit — the glasses see, the AI understands, and speaks back through the phone.

> **Status**: Phase 1 — SDK swap and project setup complete. Building toward LiveKit video streaming from glasses.

---

## Architecture

```
LiveKit Cloud Room
┌─────────────────────────────────────────────────────────┐
│                                                         │
│  Participant 1: GLASSES (LiveKit Android SDK)           │
│  └── publishes: VIDEO track only (camera, 720p)        │
│                                                         │
│  Participant 2: PHONE (LiveKit iOS SDK)                 │
│  └── publishes: AUDIO track only (microphone)           │
│  └── subscribes: agent AUDIO track (speaker playback)   │
│                                                         │
│  Participant 3: AGENT (Python, LiveKit Agents SDK)      │
│  └── Gemini RealtimeModel (video_input=True)            │
│      └── sees: glasses VIDEO track (camera feed)        │
│      └── hears: phone AUDIO track (user's voice)        │
│      └── speaks: AUDIO track → phone speaker            │
│                                                         │
└─────────────────────────────────────────────────────────┘

Phone ←── BLE ──→ Glasses    (device control: XY K900 SDK)
Phone ←── BT SPP ──→ Glasses (instant photo: Bridge app)
```

## Repository Structure

```
apps/
├── ios/                    # iOS companion app (Swift/ObjC, UIKit)
├── android/
│   └── seeitxy-bridge/     # On-glasses Android app (Camera + BT SPP + LiveKit)
└── design-system/          # React UI components

agents/
└── clara/                  # Voice agent (Python, LiveKit Agents SDK)

sdks/
├── glasses/
│   ├── ios/
│   │   ├── XYGlassesSDK/  # Swift wrapper for XingYiGlassesSDK
│   │   ├── ELGlassesSDK/  # Legacy QCSDK wrapper (reference only)
│   │   └── Vendor/         # XingYiGlassesSDK.framework + XYSDK.bundle
│   └── android/
│       └── Vendor/         # ksdk-release.aar
├── band/ios/               # ELBandSDK (wraps VeepooBleSDK)
└── ring/ios/               # ELRingSDK (wraps CRPSmartRing)
```

## Three Deliverables

### A. iOS Companion App
Fork of SeeitRed with QCSDK → XingYiGlassesSDK swap. Same UI, same voice agent pipeline. XYGlassesSDK wrapper maps all BLE commands to XY K900 SDK.

### B. On-Glasses Android App (SeeitXY Bridge)
Foreground service on K900Plus glasses:
- **BT SPP Server** — receives commands from phone, sends instant photos
- **Camera2 Capture** — single JPEG in <500ms for Clara's AI vision
- **LiveKit Video Publisher** — joins room, publishes camera for Gemini

### C. Voice Agent
Gemini RealtimeModel with `video_input=True` — sees glasses camera feed, hears phone audio, speaks back. No code changes needed from SeeitRed — same `agents/clara/agent.py`.

## Hardware

| Property | Value |
|---|---|
| Model | XY K900Plus, Android 11 (API 30) |
| CPU/RAM | ARM Cortex-A53 x4, 2GB RAM |
| Camera | 4208x3120 photo, 1920x1080@30fps video |
| Connectivity | BLE, BT SPP, WiFi |

## Quick Start

### iOS App
```bash
cd apps/ios
pod install
open SeeitRed.xcworkspace
# Link XingYiGlassesSDK.framework from sdks/glasses/ios/Vendor/
# Build and run on device (BLE requires physical hardware)
```

### Voice Agent
```bash
cd agents/clara
pip install -r requirements.txt
cp .env.example .env  # Add API keys
python agent.py start
```

### Bridge App (future)
```bash
cd apps/android/seeitxy-bridge
./gradlew assembleDebug
adb install -r app/build/outputs/apk/debug/app-debug.apk
adb shell am startservice -n com.seeitxy.bridge/.BridgeMainService
```

### Generate LiveKit Tokens
```bash
cd agents/clara
export LIVEKIT_API_KEY='...'
export LIVEKIT_API_SECRET='...'

python generate_token.py              # Phone token (Clara room)
python generate_token.py --gemini     # Phone token (Gemini room)
python generate_token.py --glasses    # Glasses token (Gemini room)
```

## SDK Mapping (QCSDK → XY K900)

| Feature | QCSDK | XY K900 SDK |
|---|---|---|
| Scan | `QCCentralManager.scan()` | `XYBleManager.xy_startScanBleDevice()` |
| Connect | `QCCentralManager.connect(peripheral)` | `XYBleManager.xy_connectBleDevice(peripheral)` |
| Battery | `getDeviceBattery()` | `sendGetBatteryVol()` |
| Photo | `setDeviceMode(.photo)` | `sendTakePhoto(name)` |
| Video | `setDeviceMode(.video)` | `sendVideoRecord(name)` |
| AI Photo | `setDeviceMode(.aiPhoto)` | `sendAiph()` |
| Heartbeat | `sendVoiceHeartbeat()` | `openHeart()` |
| AI Status | `setAISpeekModel()` | `sendSound(statusType)` |
| WiFi AP | `openWifiWithMode()` | `requestServerOpenHotspot()` |
| Media Transfer | HTTP (URLSession) | TCP Socket (XYSocketManager) |

## Development Phases

- [x] **Phase 1**: Project setup, SDK swap, UI port
- [ ] **Phase 2**: Core SDK integration verification
- [ ] **Phase 3**: Bridge app BT SPP photo transfer
- [ ] **Phase 4**: LiveKit video streaming on glasses
- [ ] **Phase 5**: Gemini Live 3-participant integration
- [ ] **Phase 6**: Polish and production
