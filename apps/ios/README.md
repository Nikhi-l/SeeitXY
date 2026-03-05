# SeeitRed — iOS Companion App

iOS companion app for **See It Glass**. Connects to the glasses over BLE, streams voice to a cloud AI agent via LiveKit WebRTC, and displays chat/health/settings UI.

## Requirements

- macOS 13+ / Xcode 15+
- iOS 18.2+ deployment target
- Physical iOS device (BLE required, simulator not supported)
- CocoaPods

## Setup

```bash
cd apps/ios
pod install
open SeeitRed.xcworkspace
# Build and run on a physical device
```

## Architecture

**Language**: Mixed Objective-C and Swift | **UI**: UIKit | **Voice**: LiveKit WebRTC | **BLE**: CoreBluetooth

### Screen Flow

```
                    ← swipe                  swipe →
┌──────────────┐           ┌──────────────┐           ┌──────────────┐
│ Chat History │ ◄───────► │  Voice Home  │ ◄───────► │  Live Chat   │
│   (page 0)   │           │   (page 1)   │           │   (page 2)   │
└──────────────┘           └──────────────┘           └──────────────┘
                                  ▲
                           default landing
```

Container: `SeeitPagingContainerViewController` — 3-page horizontal scroll with bottom tab bar.

### Design System

HexOS theme via `SeeitRedTheme`:
- Background: `#050505` (near-black)
- Accent: `#E60000` (red)
- Shapes: Chamfered hex corners, hex icon circles
- Fonts: SF Mono (labels/status), SF Pro Rounded (body)
- Glass: iOS 26 `UIGlassEffect` with hex mask fallback

### Key Directories

| Directory | Purpose |
|-----------|---------|
| `SeeitRed/VoiceHome/` | Voice orb, agent selector, paging container |
| `SeeitRed/Chat/` | Live chat, chat history, message cells, composer |
| `SeeitRed/Voice/` | LiveKit session manager, audio capture/playback |
| `SeeitRed/Components/` | Orb view, tab bar, reward manager |
| `SeeitRed/Settings/` | Settings, profile, parental controls, glasses status |
| `SeeitRed/Onboarding/` | First-run onboarding pages |
| `SeeitRed/Theme/` | SeeitRedTheme (colors, fonts, shapes, glass helpers) |
| `SeeitRed/Wearables/` | Health band/ring data screens |

## BLE SDK Wrappers

| SDK | Vendor Framework | Device |
|-----|------------------|--------|
| ELGlassesSDK | QCSDK.framework | Smart Glasses |
| ELBandSDK | VeepooBleSDK.framework | Health Band |
| ELRingSDK | CRPSmartRing.framework | Smart Ring |

Each wrapper uses `EL*` prefix, hides vendor code in `Vendor/`, and exposes clean delegate-based Swift APIs.

## Environment

Required for voice features:
- LiveKit server URL and API credentials
- OpenAI API key (for GPT-4o vision/LLM)
- Deepgram API key (STT)
- Cartesia API key (TTS)
