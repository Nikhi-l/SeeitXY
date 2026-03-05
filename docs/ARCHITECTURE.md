# Architecture Overview

This document describes the system architecture of the See It Glass platform.

## System Diagram

```
┌─────────────────────────────────────────────────────────────────────┐
│                         WEARABLE DEVICES                            │
├─────────────────┬─────────────────────┬─────────────────────────────┤
│  Smart Glasses  │    Smart Band       │      Smart Ring             │
│  (ELGlassesSDK) │    (ELBandSDK)      │      (ELRingSDK)            │
│                 │                     │                             │
│  - Camera       │  - Heart Rate       │  - Sleep Tracking           │
│  - Microphone   │  - SpO2             │  - Activity                 │
│  - WiFi Media   │  - ECG              │  - Heart Rate               │
│                 │  - Blood Pressure   │                             │
│                 │  - Sleep            │                             │
│                 │  - Steps            │                             │
└────────┬────────┴──────────┬──────────┴──────────────┬──────────────┘
         │ BLE                │ BLE                     │ BLE
         └───────────────────┬┴─────────────────────────┘
                             │
                             ▼
┌─────────────────────────────────────────────────────────────────────┐
│                          iOS APPLICATION                            │
│                                                                     │
│  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐                 │
│  │ ELGlasses   │  │ ELBandSDK   │  │ ELRingSDK   │                 │
│  │ SDK         │  │             │  │             │                 │
│  └──────┬──────┘  └──────┬──────┘  └──────┬──────┘                 │
│         │                │                │                         │
│         └────────────────┼────────────────┘                         │
│                          │                                          │
│                          ▼                                          │
│  ┌───────────────────────────────────────────────────────────────┐ │
│  │                    Core Application                           │ │
│  │                                                               │ │
│  │  - Device Management      - Health Dashboard                  │ │
│  │  - Media Gallery          - Medication Reminders              │ │
│  │  - Voice Interface        - Settings                          │ │
│  └───────────────────────────────────────────────────────────────┘ │
│                          │                                          │
│                          │ WebRTC (LiveKit)                         │
└──────────────────────────┼──────────────────────────────────────────┘
                           │
                           ▼
┌─────────────────────────────────────────────────────────────────────┐
│                        LIVEKIT CLOUD                                │
│                                                                     │
│                    Real-time Audio/Video                            │
│                    Room-based Communication                         │
└──────────────────────────┬──────────────────────────────────────────┘
                           │
                           ▼
┌─────────────────────────────────────────────────────────────────────┐
│                       SEEIT AGENT                                    │
│                                                                     │
│  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐                 │
│  │  Deepgram   │  │   GPT-4o    │  │  Cartesia   │                 │
│  │    STT      │  │    LLM      │  │    TTS      │                 │
│  └──────┬──────┘  └──────┬──────┘  └──────┬──────┘                 │
│         │                │                │                         │
│         └────────────────┼────────────────┘                         │
│                          │                                          │
│  ┌───────────────────────────────────────────────────────────────┐ │
│  │                    Agent Logic                                │ │
│  │                                                               │ │
│  │  - Voice Activity Detection  - Context Management             │ │
│  │  - Intent Classification     - Response Generation            │ │
│  │  - Function Calling          - Error Handling                 │ │
│  └───────────────────────────────────────────────────────────────┘ │
└─────────────────────────────────────────────────────────────────────┘
```

## Component Details

### Wearable Devices

#### Smart Glasses (ELGlassesSDK)
- **Connection**: BLE for commands, WiFi for media transfer
- **Capabilities**: Photo/video capture, voice recording, display overlay
- **SDK Wrapper**: `ELGCentralManager`, `ELGSDKManager`, `ELGMediaDownloader`

#### Smart Band (ELBandSDK)
- **Connection**: BLE
- **Capabilities**: Continuous health monitoring, activity tracking
- **SDK Wrapper**: `ELBBleManager` with health measurement methods

#### Smart Ring (ELRingSDK)
- **Connection**: BLE
- **Capabilities**: Sleep tracking, activity monitoring
- **SDK Wrapper**: `ELRManager` with data reading methods

### iOS Application

The iOS app serves as the central hub connecting all devices.

**Architecture Pattern**: MVC with delegate-based SDK communication

**Key Components**:
- `HomeViewController` - Main dashboard
- `VoiceAgentManager` - LiveKit integration
- Device-specific view controllers for each wearable

### LiveKit Integration

WebRTC-based real-time communication:
- **Room Management**: Creates voice session rooms
- **Audio Streaming**: Bidirectional audio with the agent
- **Token Authentication**: Secure room access

### Seeit Agent

Python-based voice AI assistant running as a LiveKit agent.

**Pipeline**:
1. **STT** (Deepgram) - Speech to text transcription
2. **LLM** (GPT-4o) - Natural language understanding and response
3. **TTS** (Cartesia) - Text to speech synthesis

**Features**:
- Multi-turn conversation memory
- Health data context awareness
- Medication reminder management
- Device control commands

## Data Flow

### Voice Command Flow

```
User speaks → Glasses mic → iOS app → LiveKit → Seeit agent
                                                    │
                                    ┌───────────────┘
                                    ▼
                              Deepgram STT
                                    │
                                    ▼
                               GPT-4o LLM
                                    │
                                    ▼
                              Cartesia TTS
                                    │
                                    ▼
Seeit agent → LiveKit → iOS app → Glasses speaker → User hears
```

### Health Data Flow

```
Smart Band/Ring → BLE → iOS SDK Wrapper → Core Data → Health Dashboard
                                              │
                                              ▼
                                    Seeit Agent (context)
```

## Security Considerations

- **BLE Pairing**: Secure bonding with wearables
- **API Keys**: Stored in environment variables, never committed
- **LiveKit Tokens**: Short-lived, server-generated
- **Health Data**: Local storage with encryption

## Technology Stack

| Component | Technology |
|-----------|------------|
| iOS App | Swift/Objective-C, UIKit |
| SDKs | Swift wrappers over vendor frameworks |
| Voice Agent | Python, LiveKit Agents SDK |
| Real-time Comm | LiveKit (WebRTC) |
| STT | Deepgram |
| LLM | OpenAI GPT-4o |
| TTS | Cartesia |
| Design System | React, TypeScript |
