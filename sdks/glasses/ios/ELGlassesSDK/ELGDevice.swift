//
//  ELGDevice.swift
//  ELGlassesSDK
//
//  Smart glasses device wrapper providing a clean, generic API.
//

import Foundation
import CoreBluetooth

/// Device type enumeration
@objc public enum ELGDeviceType: Int {
    case unknown = 0
    case watch
    case ring
    case glasses
}

/// Connection state enumeration
@objc public enum ELGConnectionState: Int {
    case unknown = 0
    case unbound
    case connecting
    case connected
    case disconnecting
    case disconnected
}

/// Bluetooth adapter state
@objc public enum ELGBluetoothState: Int {
    case unknown = 0
    case resetting
    case unsupported
    case unauthorized
    case poweredOff
    case poweredOn
}

/// Represents a discovered smart glasses device
@objc public class ELGDevice: NSObject {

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

    /// Internal initializer from vendor type
    internal init(vendorPeripheral: Any) {
        // Cast from QCBlePeripheral if available
        if let mirror = Mirror(reflecting: vendorPeripheral).children.first(where: { $0.label == "peripheral" }),
           let cbPeripheral = mirror.value as? CBPeripheral {
            self.peripheral = cbPeripheral
        } else {
            fatalError("Invalid vendor peripheral type")
        }
        super.init()

        // Extract other properties via reflection
        let mirror = Mirror(reflecting: vendorPeripheral)
        for child in mirror.children {
            switch child.label {
            case "mac":
                self.macAddress = child.value as? String
            case "advertisementData":
                self.advertisementData = child.value as? [String: Any]
            case "RSSI":
                self.rssi = child.value as? NSNumber
            case "isPaired":
                self.isPaired = child.value as? Bool ?? false
            default:
                break
            }
        }
    }
}

/// Battery information
@objc public class ELGBatteryInfo: NSObject {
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
@objc public class ELGDeviceVersion: NSObject {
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
@objc public class ELGMediaStats: NSObject {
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
@objc public class ELGVolumeInfo: NSObject {
    @objc public var mediaVolume: Int = 50
    @objc public var callVolume: Int = 50
    @objc public var notificationVolume: Int = 50

    @objc public override init() {
        super.init()
    }

    @objc public init(media: Int, call: Int, notification: Int) {
        self.mediaVolume = media
        self.callVolume = call
        self.notificationVolume = notification
        super.init()
    }
}
