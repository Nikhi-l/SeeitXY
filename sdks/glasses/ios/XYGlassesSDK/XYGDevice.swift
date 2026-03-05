//
//  XYGDevice.swift
//  XYGlassesSDK
//
//  Smart glasses device wrapper for XY K900.
//  Maps ELGDevice API to XingYiGlassesSDK types.
//

import Foundation
import CoreBluetooth

/// Device type enumeration
@objc public enum XYGDeviceType: Int {
    case unknown = 0
    case watch
    case ring
    case glasses
}

/// Connection state enumeration
@objc public enum XYGConnectionState: Int {
    case unknown = 0
    case disconnected
    case connecting
    case connected
    case disconnecting
}

/// Bluetooth adapter state
@objc public enum XYGBluetoothState: Int {
    case unknown = 0
    case resetting
    case unsupported
    case unauthorized
    case poweredOff
    case poweredOn
}

// MARK: - Backward-compatible aliases (for SeeitRed code using ELG* names)

public typealias ELGDeviceType = XYGDeviceType
public typealias ELGConnectionState = XYGConnectionState
public typealias ELGBluetoothState = XYGBluetoothState

/// Represents a discovered XY K900 smart glasses device
@objc public class XYGDevice: NSObject {

    /// The underlying CoreBluetooth peripheral
    @objc public let peripheral: CBPeripheral

    /// Device MAC address
    @objc public var macAddress: String?

    /// Advertisement data from discovery
    @objc public var advertisementData: [String: Any]?

    /// Signal strength (RSSI)
    @objc public var rssi: NSNumber?

    /// Whether the device is currently paired
    @objc public var isPaired: Bool = false

    /// Device name (from peripheral or advertisement)
    @objc public var name: String? {
        return peripheral.name ?? advertisementData?[CBAdvertisementDataLocalNameKey] as? String
    }

    /// Unique identifier for the device
    @objc public var identifier: UUID {
        return peripheral.identifier
    }

    /// Initialize with a CoreBluetooth peripheral
    @objc public init(peripheral: CBPeripheral) {
        self.peripheral = peripheral
        super.init()
    }

    /// Initialize from XY BLE scan callback data
    internal init(peripheral: CBPeripheral, advertisementData: [String: Any], rssi: NSNumber) {
        self.peripheral = peripheral
        self.advertisementData = advertisementData
        self.rssi = rssi
        super.init()
    }
}

/// Battery information
@objc public class XYGBatteryInfo: NSObject {
    /// Battery level percentage (0-100)
    @objc public let level: Int

    /// Whether the device is currently charging
    @objc public let isCharging: Bool

    @objc public init(level: Int, isCharging: Bool) {
        self.level = level
        self.isCharging = isCharging
        super.init()
    }
}

/// Device version information
@objc public class XYGDeviceVersion: NSObject {
    @objc public let hardwareVersion: String
    @objc public let firmwareVersion: String
    @objc public let softwareVersion: String
    @objc public let protocolVersion: String

    @objc public init(hardware: String, firmware: String, software: String, protocol: String) {
        self.hardwareVersion = hardware
        self.firmwareVersion = firmware
        self.softwareVersion = software
        self.protocolVersion = `protocol`
        super.init()
    }
}

/// Media statistics from the device
@objc public class XYGMediaStats: NSObject {
    @objc public let photoCount: Int
    @objc public let videoCount: Int
    @objc public let audioCount: Int
    @objc public let totalSize: Int

    @objc public init(photos: Int, videos: Int, audios: Int, totalSize: Int) {
        self.photoCount = photos
        self.videoCount = videos
        self.audioCount = audios
        self.totalSize = totalSize
        super.init()
    }
}

/// Volume configuration model
@objc public class XYGVolumeInfo: NSObject {
    @objc public var mediaVolume: Int = 50
    @objc public var callVolume: Int = 50
    @objc public var notificationVolume: Int = 50
    @objc public var systemVolume: Int = 50

    @objc public override init() {
        super.init()
    }

    @objc public init(media: Int, call: Int, notification: Int, system: Int = 50) {
        self.mediaVolume = media
        self.callVolume = call
        self.notificationVolume = notification
        self.systemVolume = system
        super.init()
    }
}

/// Storage information
@objc public class XYGStorageInfo: NSObject {
    @objc public let totalMB: Int
    @objc public let usedMB: Int
    @objc public var freeMB: Int { totalMB - usedMB }

    @objc public init(totalMB: Int, usedMB: Int) {
        self.totalMB = totalMB
        self.usedMB = usedMB
        super.init()
    }
}

// MARK: - Backward-compatible aliases

public typealias ELGBatteryInfo = XYGBatteryInfo
public typealias ELGDeviceVersion = XYGDeviceVersion
public typealias ELGMediaStats = XYGMediaStats
public typealias ELGVolumeInfo = XYGVolumeInfo
public typealias ELGDevice = XYGDevice
