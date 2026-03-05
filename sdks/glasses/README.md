# ELGlassesSDK

Smart glasses SDK wrapper providing a clean, generic API over the vendor framework.

## Structure

```
glasses/
├── ios/
│   ├── ELGlassesSDK/     # Public Swift wrapper layer
│   └── Vendor/           # Original vendor framework (internal)
├── android/              # Android SDK (if available)
└── docs/                 # API documentation
```

## iOS Integration

### CocoaPods

```ruby
pod 'ELGlassesSDK', :path => '../../sdks/glasses/ios'
```

### Manual

1. Add `Vendor/QCSDK.framework` to your project
2. Add `ELGlassesSDK/` Swift files to your target

## Usage

```swift
import ELGlassesSDK

// Connect to glasses
let manager = ELGCentralManager.shared
manager.delegate = self
manager.scanForDevices()

// Handle connection
func centralManager(_ manager: ELGCentralManager, didDiscover device: ELGDevice) {
    manager.connect(to: device)
}
```

## Features

- BLE device discovery and connection
- WiFi media transfer
- Camera control
- Audio streaming
