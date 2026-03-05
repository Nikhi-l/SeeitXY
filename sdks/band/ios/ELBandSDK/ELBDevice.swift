//
//  ELBDevice.swift
//  ELBandSDK
//
//  Smart band device wrapper providing a clean, generic API.
//

import Foundation
import CoreBluetooth

// MARK: - Connection States

/// Bluetooth central manager state
@objc public enum ELBBluetoothState: Int {
    case unknown = 0
    case resetting = 1
    case unsupported = 2
    case unauthorized = 3
    case poweredOff = 4
    case poweredOn = 5
}

/// Device connection state
@objc public enum ELBConnectionState: Int {
    case disconnected = 0
    case connecting = 1
    case connected = 2
    case disconnecting = 3
    case verifyingPassword = 4
    case verified = 5
    case failed = 6
    case timeout = 7
}

/// Device charge state
@objc public enum ELBChargeState: Int {
    case unknown = 0
    case notCharging = 1
    case charging = 2
    case full = 3
}

// MARK: - Device Model

/// Represents a discovered smart band device
@objc public class ELBDevice: NSObject {

    /// The underlying CoreBluetooth peripheral
    @objc public let peripheral: CBPeripheral

    /// Device MAC address
    @objc public var macAddress: String?

    /// Device name
    @objc public var name: String? {
        return peripheral.name
    }

    /// Unique identifier
    @objc public var identifier: UUID {
        return peripheral.identifier
    }

    /// Signal strength (RSSI)
    @objc public var rssi: NSNumber?

    /// Whether device is connected
    @objc public var isConnected: Bool = false

    /// Initialize with a CoreBluetooth peripheral
    @objc public init(peripheral: CBPeripheral) {
        self.peripheral = peripheral
        super.init()
    }
}

// MARK: - Battery Info

/// Battery information model
@objc public class ELBBatteryInfo: NSObject {
    /// Battery level (0-100 if percentage, 0-4 if bars)
    @objc public let level: Int

    /// Whether the level is a percentage
    @objc public let isPercentage: Bool

    /// Whether the device is low on battery
    @objc public let isLowBattery: Bool

    /// Charge state
    @objc public let chargeState: ELBChargeState

    @objc public init(level: Int, isPercentage: Bool, isLowBattery: Bool, chargeState: ELBChargeState) {
        self.level = level
        self.isPercentage = isPercentage
        self.isLowBattery = isLowBattery
        self.chargeState = chargeState
        super.init()
    }
}

// MARK: - Health Data Models

/// Heart rate measurement result
@objc public class ELBHeartRateResult: NSObject {
    @objc public let value: Int
    @objc public let timestamp: Date

    @objc public init(value: Int, timestamp: Date = Date()) {
        self.value = value
        self.timestamp = timestamp
        super.init()
    }
}

/// Blood oxygen (SpO2) measurement result
@objc public class ELBOxygenResult: NSObject {
    @objc public let value: Int
    @objc public let timestamp: Date

    @objc public init(value: Int, timestamp: Date = Date()) {
        self.value = value
        self.timestamp = timestamp
        super.init()
    }
}

/// Blood pressure measurement result
@objc public class ELBBloodPressureResult: NSObject {
    @objc public let systolic: Int  // High pressure
    @objc public let diastolic: Int // Low pressure
    @objc public let timestamp: Date

    @objc public init(systolic: Int, diastolic: Int, timestamp: Date = Date()) {
        self.systolic = systolic
        self.diastolic = diastolic
        self.timestamp = timestamp
        super.init()
    }
}

/// Blood glucose measurement result
@objc public class ELBBloodGlucoseResult: NSObject {
    /// Blood glucose value (multiplied by 100, e.g. 5.5 mmol/L = 550)
    @objc public let value: Int
    @objc public let timestamp: Date

    /// Get actual value in mmol/L
    @objc public var valueInMmolL: Double {
        return Double(value) / 100.0
    }

    /// Get value in mg/dL
    @objc public var valueInMgDL: Double {
        return floor(valueInMmolL * 18 + 0.5)
    }

    @objc public init(value: Int, timestamp: Date = Date()) {
        self.value = value
        self.timestamp = timestamp
        super.init()
    }
}

/// Temperature measurement result
@objc public class ELBTemperatureResult: NSObject {
    /// Temperature value (multiplied by 10, e.g. 36.5°C = 365)
    @objc public let value: Int
    /// Original/skin temperature value (multiplied by 10)
    @objc public let originalValue: Int
    @objc public let timestamp: Date

    /// Get actual temperature in Celsius
    @objc public var temperatureCelsius: Double {
        return Double(value) / 10.0
    }

    /// Get skin temperature in Celsius
    @objc public var skinTemperatureCelsius: Double {
        return Double(originalValue) / 10.0
    }

    @objc public init(value: Int, originalValue: Int, timestamp: Date = Date()) {
        self.value = value
        self.originalValue = originalValue
        self.timestamp = timestamp
        super.init()
    }
}

/// Step count data
@objc public class ELBStepData: NSObject {
    @objc public let steps: Int
    @objc public let distance: Double // meters
    @objc public let calories: Double // kcal
    @objc public let date: Date

    @objc public init(steps: Int, distance: Double, calories: Double, date: Date = Date()) {
        self.steps = steps
        self.distance = distance
        self.calories = calories
        self.date = date
        super.init()
    }
}

/// Sleep data model
@objc public class ELBSleepData: NSObject {
    @objc public let startTime: Date
    @objc public let endTime: Date
    @objc public let deepSleepMinutes: Int
    @objc public let lightSleepMinutes: Int
    @objc public let awakeMinutes: Int

    @objc public var totalSleepMinutes: Int {
        return deepSleepMinutes + lightSleepMinutes
    }

    @objc public init(startTime: Date, endTime: Date, deepSleep: Int, lightSleep: Int, awake: Int) {
        self.startTime = startTime
        self.endTime = endTime
        self.deepSleepMinutes = deepSleep
        self.lightSleepMinutes = lightSleep
        self.awakeMinutes = awake
        super.init()
    }
}

/// ECG measurement data
@objc public class ELBECGData: NSObject {
    @objc public let waveformData: [NSNumber]
    @objc public let heartRate: Int
    @objc public let timestamp: Date

    @objc public init(waveform: [NSNumber], heartRate: Int, timestamp: Date = Date()) {
        self.waveformData = waveform
        self.heartRate = heartRate
        self.timestamp = timestamp
        super.init()
    }
}

/// Body composition data
@objc public class ELBBodyComposition: NSObject {
    @objc public let weight: Double // kg
    @objc public let bmi: Double
    @objc public let bodyFatPercentage: Double
    @objc public let muscleMass: Double
    @objc public let boneMass: Double
    @objc public let waterPercentage: Double
    @objc public let timestamp: Date

    @objc public init(weight: Double, bmi: Double, bodyFat: Double, muscle: Double, bone: Double, water: Double, timestamp: Date = Date()) {
        self.weight = weight
        self.bmi = bmi
        self.bodyFatPercentage = bodyFat
        self.muscleMass = muscle
        self.boneMass = bone
        self.waterPercentage = water
        self.timestamp = timestamp
        super.init()
    }
}

/// Personal information for device sync
@objc public class ELBPersonalInfo: NSObject {
    @objc public var height: Int = 175 // cm
    @objc public var weight: Int = 70 // kg
    @objc public var birthYear: Int = 1990
    @objc public var gender: Int = 1 // 0 = female, 1 = male
    @objc public var targetSteps: Int = 10000

    @objc public override init() {
        super.init()
    }

    @objc public init(height: Int, weight: Int, birthYear: Int, gender: Int, targetSteps: Int) {
        self.height = height
        self.weight = weight
        self.birthYear = birthYear
        self.gender = gender
        self.targetSteps = targetSteps
        super.init()
    }
}
