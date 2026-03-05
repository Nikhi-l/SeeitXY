//
//  ELBandSDK.swift
//  ELBandSDK
//
//  Smart band SDK umbrella file.
//  Import this to get all ELBandSDK types.
//

import Foundation

/// ELBandSDK version
public let ELBandSDKVersion = "1.0.0"

/// ELBandSDK namespace
public enum ELBandSDK {
    /// SDK version string
    public static var version: String { ELBandSDKVersion }

    /// Initialize the SDK
    public static func initialize() {
        // Ensure managers are initialized
        _ = ELBBleManager.shared
    }
}

// MARK: - Convenience Type Aliases

/// Type alias for the BLE manager
public typealias BandBleManager = ELBBleManager

/// Type alias for the device
public typealias BandDevice = ELBDevice

/// Type alias for battery info
public typealias BandBatteryInfo = ELBBatteryInfo

/// Type alias for heart rate result
public typealias BandHeartRateResult = ELBHeartRateResult

/// Type alias for oxygen result
public typealias BandOxygenResult = ELBOxygenResult

/// Type alias for blood pressure result
public typealias BandBloodPressureResult = ELBBloodPressureResult

/// Type alias for blood glucose result
public typealias BandBloodGlucoseResult = ELBBloodGlucoseResult

/// Type alias for temperature result
public typealias BandTemperatureResult = ELBTemperatureResult

/// Type alias for step data
public typealias BandStepData = ELBStepData

/// Type alias for sleep data
public typealias BandSleepData = ELBSleepData

/// Type alias for ECG data
public typealias BandECGData = ELBECGData

/// Type alias for body composition
public typealias BandBodyComposition = ELBBodyComposition

/// Type alias for personal info
public typealias BandPersonalInfo = ELBPersonalInfo
