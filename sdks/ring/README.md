# ELRingSDK

Smart ring SDK wrapper providing a clean, generic API over the vendor framework.

## Structure

```
ring/
├── ios/
│   ├── ELRingSDK/        # Public Swift wrapper layer
│   └── Vendor/           # Original vendor framework (internal)
└── docs/                 # API documentation
```

## iOS Integration

### CocoaPods

```ruby
pod 'ELRingSDK', :path => '../../sdks/ring/ios'
```

### Manual

1. Add `Vendor/CRPSmartRing.framework` to your project
2. Add `ELRingSDK/` Swift files to your target

## Usage

```swift
import ELRingSDK

// Discover rings
let discovery = ELRDiscovery.shared
discovery.delegate = self
discovery.startScan()

// Connect and read data
let manager = ELRManager.shared
manager.connect(to: device)
manager.readSleepData { result in
    // Handle sleep data
}
```

## Features

- BLE device discovery and connection
- Sleep tracking
- Heart rate monitoring
- Activity tracking
- Battery status
