//
//  ELRDevice.swift
//  ELRingSDK
//
//  Smart ring device wrapper providing a clean, generic API.
//

import Foundation
import CoreBluetooth

// MARK: - Bluetooth State

/// Bluetooth state enumeration
@objc public enum ELRBluetoothState: Int {
    case unknown = 0
    case resetting = 1
    case unsupported = 2
    case unauthorized = 3
    case poweredOff = 4
    case poweredOn = 5
}

/// Connection error types
@objc public enum ELRError: Int {
    case none = 0
    case timeout = 1
    case connectionFailed = 2
    case disconnected = 3
    case notSupported = 4
    case bluetoothOff = 5
}

// MARK: - Device Model

/// Represents a discovered smart ring device
@objc public class ELRDevice: NSObject {

    /// Device name
    @objc public let name: String

    /// Signal strength (RSSI)
    @objc public let rssi: NSNumber

    /// The underlying CoreBluetooth peripheral (if available)
    @objc public var peripheral: CBPeripheral?

    /// Whether device is connected
    @objc public var isConnected: Bool = false

    /// Device identifier
    @objc public var identifier: UUID? {
        return peripheral?.identifier
    }

    /// Initialize with name and RSSI
    @objc public init(name: String, rssi: NSNumber) {
        self.name = name
        self.rssi = rssi
        super.init()
    }

    /// Initialize with peripheral
    @objc public init(peripheral: CBPeripheral, rssi: NSNumber) {
        self.name = peripheral.name ?? "Unknown Ring"
        self.rssi = rssi
        self.peripheral = peripheral
        super.init()
    }
}

// MARK: - Battery Info

/// Battery information model
@objc public class ELRBatteryInfo: NSObject {
    /// Battery level percentage (0-100)
    @objc public let level: Int

    /// Battery voltage in mV
    @objc public let voltage: Int

    @objc public init(level: Int, voltage: Int) {
        self.level = level
        self.voltage = voltage
        super.init()
    }
}

// MARK: - Health Data Models

/// Blood pressure record
@objc public class ELRBloodPressureRecord: NSObject {
    /// Systolic blood pressure (SBP)
    @objc public let systolic: Int

    /// Diastolic blood pressure (DBP)
    @objc public let diastolic: Int

    /// Timestamp (seconds since epoch)
    @objc public let timestamp: Int

    /// Date representation
    @objc public var date: Date {
        return Date(timeIntervalSince1970: TimeInterval(timestamp))
    }

    @objc public init(systolic: Int, diastolic: Int, timestamp: Int) {
        self.systolic = systolic
        self.diastolic = diastolic
        self.timestamp = timestamp
        super.init()
    }
}

/// Heart rate record
@objc public class ELRHeartRateRecord: NSObject {
    @objc public let value: Int
    @objc public let timestamp: Date

    @objc public init(value: Int, timestamp: Date = Date()) {
        self.value = value
        self.timestamp = timestamp
        super.init()
    }
}

/// Sleep data record
@objc public class ELRSleepRecord: NSObject {
    @objc public let deepSleepMinutes: Int
    @objc public let lightSleepMinutes: Int
    @objc public let awakeMinutes: Int
    @objc public let startTime: Date
    @objc public let endTime: Date

    @objc public var totalSleepMinutes: Int {
        return deepSleepMinutes + lightSleepMinutes
    }

    @objc public init(deepSleep: Int, lightSleep: Int, awake: Int, start: Date, end: Date) {
        self.deepSleepMinutes = deepSleep
        self.lightSleepMinutes = lightSleep
        self.awakeMinutes = awake
        self.startTime = start
        self.endTime = end
        super.init()
    }
}

/// Activity data record
@objc public class ELRActivityRecord: NSObject {
    @objc public let steps: Int
    @objc public let calories: Int // kcal
    @objc public let distance: Int // meters
    @objc public let date: Date

    @objc public init(steps: Int, calories: Int, distance: Int, date: Date = Date()) {
        self.steps = steps
        self.calories = calories
        self.distance = distance
        self.date = date
        super.init()
    }
}

/// Activity reminder settings
@objc public class ELRActivityReminder: NSObject {
    /// Whether reminder is enabled
    @objc public var isEnabled: Bool

    /// Reminder period in minutes
    @objc public var periodMinutes: Int

    /// Target steps before reminder
    @objc public var targetSteps: Int

    /// Start hour (0-23)
    @objc public var startHour: Int

    /// End hour (0-23)
    @objc public var endHour: Int

    @objc public init(enabled: Bool, period: Int, steps: Int, startHour: Int, endHour: Int) {
        self.isEnabled = enabled
        self.periodMinutes = period
        self.targetSteps = steps
        self.startHour = startHour
        self.endHour = endHour
        super.init()
    }

    @objc public override init() {
        self.isEnabled = false
        self.periodMinutes = 60
        self.targetSteps = 100
        self.startHour = 8
        self.endHour = 22
        super.init()
    }
}

/// Daily activity summary
@objc public class ELRDailyActivity: NSObject {
    @objc public let day: Int // Days ago (0 = today)
    @objc public let activityMinutes: [NSNumber] // Activity per hour

    @objc public init(day: Int, activityMinutes: [NSNumber]) {
        self.day = day
        self.activityMinutes = activityMinutes
        super.init()
    }
}
