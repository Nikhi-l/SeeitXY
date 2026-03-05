
This file provides context for AI assistants working with this codebase.

## Project Overview

SeeitXY is the AI companion platform for **XY K900 smart glasses**. Fork of SeeitRed with the QCSDK swapped for XingYiGlassesSDK. Three components work together:

1. **iOS App** — companion app on phone (BLE control, audio I/O, LiveKit)
2. **Bridge App** — Android service ON the glasses (BT SPP photos, LiveKit video streaming)
3. **Voice Agent** — Python agent (Gemini RealtimeModel sees glasses camera, speaks to phone)

**Key difference from SeeitRed:** Glasses are a LiveKit room participant, publishing their own video track directly. No RTMP, no frame extraction. Phone handles audio only.

## Repository Structure

```
apps/
├── ios/                    # iOS companion app (Obj-C + Swift, UIKit)
├── android/
│   └── seeitxy-bridge/     # On-glasses Android app (BT SPP + Camera + LiveKit)
└── design-system/          # React UI components

agents/
└── clara/                  # Voice agent (Python, LiveKit Agents SDK)

sdks/
├── glasses/
│   ├── ios/
│   │   ├── XYGlassesSDK/  # Swift wrapper for XingYiGlassesSDK (USE THIS)
│   │   ├── ELGlassesSDK/  # Legacy QCSDK wrapper (reference only)
│   │   └── Vendor/         # XingYiGlassesSDK.framework + XYSDK.bundle
│   └── android/Vendor/     # ksdk-release.aar
├── band/ios/               # ELBandSDK (wraps VeepooBleSDK)
└── ring/ios/               # ELRingSDK (wraps CRPSmartRing)
```

## Key Technologies

| Component | Stack |
|-----------|-------|
| iOS App | Swift/Obj-C, UIKit, CoreBluetooth, LiveKitClient |
| Bridge App | Java, Camera2, Bluetooth SPP, LiveKit Android SDK |
| Voice Agent | Python, LiveKit Agents SDK, Gemini Live, GPT-4o, Deepgram, Cartesia |
| Glasses SDK | XingYiGlassesSDK.framework (XYBleManager, XYSocketManager) |

## SDK Architecture

**XYGlassesSDK** wraps XingYiGlassesSDK.framework:
- `XYGCentralManager` — BLE scan/connect via `XYBleManager` block callbacks
- `XYGSDKManager` — device commands (battery, photo, video, AI status, heartbeat)
- `XYGMediaDownloader` — TCP socket file transfer via `XYSocketManager`
- `XYGDevice` — device model types

**Compatibility layer** (`QCCentralManager.h/.m`): wraps XYBleManager behind the old QC* API so existing ObjC code (DeviceDiscoveryViewController, QCScanViewController) works unchanged.

**VoiceSessionManager.swift** uses XYBleManager directly for:
- `sendAiph()` — AI photo capture
- `sendSound(.start/.chat/.stop)` — AI status indicator on glasses
- `openHeart()` — BLE heartbeat

## iOS App Architecture

HexOS design system (`SeeitRedTheme`): dark bg, red accents, chamfered hex shapes, mono fonts.

3-page horizontal scroll: Chat History | Voice Home (center) | Live Chat

### Key Files

| File | Purpose |
|------|---------|
| `Voice/VoiceSessionManager.swift` | Session lifecycle, XY SDK commands, image capture |
| `Voice/LiveKitVoiceSession.swift` | LiveKit room, audio/video tracks, data channel |
| `Voice/VoiceProviderConfig.swift` | Provider selection (Clara/ELDA/Gemini) |
| `scan/DeviceDiscoveryViewController.swift` | BLE scan UI (uses QCCentralManager compat layer) |
| `Components/ClaraOrbView.swift` | Animated voice orb |
| `Theme/SeeitRedTheme.swift` | Design system |
| `agents/clara/agent.py` | Voice agent |

## Bridge App (Android, on glasses)

`apps/android/seeitxy-bridge/` — foreground service on K900Plus:
- `BridgeMainService` — orchestrator
- `BluetoothSPPServer` — RFCOMM for phone commands + photo transfer
- `PhotoCaptureManager` — Camera2 instant JPEG
- `LiveKitVideoPublisher` — joins LiveKit room, publishes camera video
- `BootReceiver` — auto-start on boot

## Development Commands

```bash
# iOS
cd apps/ios && pod install && open SeeitRed.xcworkspace

# Voice Agent
cd agents/clara && pip install -r requirements.txt && python agent.py start

# Bridge App
cd apps/android/seeitxy-bridge && ./gradlew assembleDebug
adb install -r app/build/outputs/apk/debug/app-debug.apk

# Token generation (3 participants)
cd agents/clara
python generate_token.py              # Phone (Clara room)
python generate_token.py --gemini     # Phone (Gemini room)
python generate_token.py --glasses    # Glasses (Gemini room)
```

## Common Tasks

### Adding a glasses command
1. Check `XYBleManager.h` in `sdks/glasses/ios/Vendor/XingYiGlassesSDK.framework/Headers/`
2. Add method to `XYGSDKManager.swift`
3. Response arrives via `receiveDataBlock` (XYBleRespondModel)

### Modifying voice agent
1. Edit `agents/clara/agent.py`
2. No changes needed for Gemini video — it auto-subscribes to glasses video track

### Building Bridge app
1. Edit Java files in `apps/android/seeitxy-bridge/app/src/main/java/com/seeitxy/bridge/`
2. `./gradlew assembleDebug && adb install -r ...`
3. `adb logcat -s SeeitXYBridge` for logs
