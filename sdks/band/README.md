# ELBandSDK

Smart band SDK wrapper providing a clean, generic API over the vendor framework.

## Structure

```
band/
├── ios/
│   ├── ELBandSDK/        # Public Swift wrapper layer
│   └── Vendor/           # Original vendor framework (internal)
├── demo/                 # Sample code
└── docs/                 # API documentation
```

## iOS Integration

### CocoaPods

```ruby
pod 'ELBandSDK', :path => '../../sdks/band/ios'
```

### Manual

1. Add `Vendor/VeepooBleSDK.framework` to your project
2. Add `ELBandSDK/` Swift files to your target

## Usage

```swift
import ELBandSDK

// Connect to band
let manager = ELBBleManager.shared
manager.delegate = self
manager.scanForDevices()

// Read health data
manager.readHeartRate { result in
    switch result {
    case .success(let heartRate):
        print("Heart rate: \(heartRate) BPM")
    case .failure(let error):
        print("Error: \(error)")
    }
}
```

## Features

- BLE device discovery and connection
- Heart rate monitoring
- Blood oxygen (SpO2) measurement
- ECG recording
- Sleep tracking
- Step counting
- Blood pressure estimation
- Body composition analysis
