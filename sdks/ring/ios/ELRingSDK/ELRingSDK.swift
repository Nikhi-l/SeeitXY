//
//  ELRingSDK.swift
//  ELRingSDK
//
//  Smart ring SDK umbrella file.
//  Import this to get all ELRingSDK types.
//

import Foundation

/// ELRingSDK version
public let ELRingSDKVersion = "1.0.0"

/// ELRingSDK namespace
public enum ELRingSDK {
    /// SDK version string
    public static var version: String { ELRingSDKVersion }

    /// Initialize the SDK
    public static func initialize() {
        // Ensure manager is initialized
        _ = ELRManager.shared
    }
}

// MARK: - Convenience Type Aliases

/// Type alias for the manager
public typealias RingManager = ELRManager

/// Type alias for the manager delegate
public typealias RingManagerDelegate = ELRManagerDelegate

/// Type alias for the device
public typealias RingDevice = ELRDevice

/// Type alias for Bluetooth state
public typealias RingBluetoothState = ELRBluetoothState

/// Type alias for error types
public typealias RingError = ELRError

/// Type alias for battery info
public typealias RingBatteryInfo = ELRBatteryInfo

/// Type alias for blood pressure record
public typealias RingBloodPressureRecord = ELRBloodPressureRecord

/// Type alias for heart rate record
public typealias RingHeartRateRecord = ELRHeartRateRecord

/// Type alias for sleep record
public typealias RingSleepRecord = ELRSleepRecord

/// Type alias for activity record
public typealias RingActivityRecord = ELRActivityRecord

/// Type alias for activity reminder
public typealias RingActivityReminder = ELRActivityReminder

/// Type alias for daily activity
public typealias RingDailyActivity = ELRDailyActivity
