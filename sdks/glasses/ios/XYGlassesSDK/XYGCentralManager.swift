//
//  XYGCentralManager.swift
//  XYGlassesSDK
//
//  Central manager for BLE device discovery and connection.
//  Wraps XYBleManager from XingYiGlassesSDK.
//

import Foundation
import CoreBluetooth

// MARK: - Delegate Protocol

/// Delegate protocol for receiving central manager events
@objc public protocol XYGCentralManagerDelegate: AnyObject {

    /// Called when the connection state changes
    @objc optional func centralManager(_ manager: XYGCentralManager, didChangeState state: XYGConnectionState)

    /// Called when Bluetooth adapter state changes
    @objc optional func centralManager(_ manager: XYGCentralManager, didChangeBluetoothState state: XYGBluetoothState)

    /// Called when devices are discovered during scanning
    @objc optional func centralManager(_ manager: XYGCentralManager, didDiscoverDevices devices: [XYGDevice])

    /// Called when scanning completes
    @objc optional func centralManagerDidFinishScanning(_ manager: XYGCentralManager)

    /// Called when connection fails
    @objc optional func centralManager(_ manager: XYGCentralManager, didFailToConnect device: XYGDevice, error: Error?)
}

// MARK: - Central Manager

/// Manages BLE discovery and connection for XY K900 smart glasses.
/// Uses XYBleManager (block-based callbacks) from XingYiGlassesSDK.
@objc public class XYGCentralManager: NSObject {

    // MARK: - Singleton

    /// Shared instance
    @objc public static let shared = XYGCentralManager()

    // MARK: - Properties

    /// Delegate for receiving events
    @objc public weak var delegate: XYGCentralManagerDelegate?

    /// Currently connected device
    @objc public private(set) var connectedDevice: XYGDevice?

    /// Current connection state
    @objc public private(set) var connectionState: XYGConnectionState = .unknown

    /// Current Bluetooth adapter state
    @objc public private(set) var bluetoothState: XYGBluetoothState = .unknown

    /// Whether scanning is in progress
    @objc public private(set) var isScanning: Bool = false

    /// Discovered devices
    @objc public private(set) var discoveredDevices: [XYGDevice] = []

    // MARK: - Private Properties

    private let bleManager: XYBleManager

    // MARK: - Initialization

    private override init() {
        self.bleManager = XYBleManager.sharedInstance()
        super.init()
        setupCallbacks()
    }

    private func setupCallbacks() {
        // Device discovery callback
        bleManager.discoverDeviceBlock = { [weak self] peripheral, advertisementData, rssi in
            guard let self, let peripheral = peripheral else { return }
            let device = XYGDevice(peripheral: peripheral, advertisementData: advertisementData ?? [:], rssi: rssi ?? NSNumber(value: -100))

            // Extract MAC from advertisement data or device name
            if let name = peripheral.name, name.hasPrefix("Xy3BLE_") {
                device.macAddress = String(name.dropFirst(7))
            }

            // Add to discovered list if not already present
            if !self.discoveredDevices.contains(where: { $0.peripheral.identifier == peripheral.identifier }) {
                self.discoveredDevices.append(device)
            } else {
                // Update existing entry
                if let idx = self.discoveredDevices.firstIndex(where: { $0.peripheral.identifier == peripheral.identifier }) {
                    self.discoveredDevices[idx].rssi = rssi
                    self.discoveredDevices[idx].advertisementData = advertisementData
                }
            }

            DispatchQueue.main.async {
                self.delegate?.centralManager?(self, didDiscoverDevices: self.discoveredDevices)
            }
        }

        // Connection status callback
        bleManager.connectStatusBlock = { [weak self] isConnected in
            guard let self else { return }

            DispatchQueue.main.async {
                if isConnected {
                    self.connectionState = .connected
                    // Set connectedDevice to the first discovered device (most recently connected)
                    if self.connectedDevice == nil, let first = self.discoveredDevices.first {
                        self.connectedDevice = first
                    }
                    self.delegate?.centralManager?(self, didChangeState: .connected)
                } else {
                    let wasConnected = self.connectionState == .connected
                    self.connectionState = .disconnected
                    self.connectedDevice = nil

                    if wasConnected {
                        self.delegate?.centralManager?(self, didChangeState: .disconnected)
                    } else {
                        // Connection attempt failed
                        let device = self.discoveredDevices.first ?? XYGDevice(peripheral: CBPeripheral())
                        self.delegate?.centralManager?(self, didFailToConnect: device, error: nil)
                    }
                }
            }
        }

        // BLE response data callback (used by SDKManager)
        bleManager.receiveDataBlock = { respondModel in
            guard let model = respondModel else { return }
            // Forward to SDKManager for command response handling
            NotificationCenter.default.post(
                name: .xyBleDidReceiveResponse,
                object: nil,
                userInfo: ["model": model]
            )
        }

        // Original data callback
        bleManager.receiveOriginalDataBlock = { data in
            guard let data = data else { return }
            NotificationCenter.default.post(
                name: .xyBleDidReceiveOriginalData,
                object: nil,
                userInfo: ["data": data]
            )
        }
    }

    // MARK: - Public Methods

    /// Start scanning for XY glasses devices
    @objc public func scan() {
        guard !isScanning else { return }
        isScanning = true
        discoveredDevices.removeAll()
        bleManager.xy_startScanBleDevice()

        // Auto-stop after 30 seconds
        DispatchQueue.main.asyncAfter(deadline: .now() + 30) { [weak self] in
            guard let self, self.isScanning else { return }
            self.stopScan()
            self.delegate?.centralManagerDidFinishScanning?(self)
        }
    }

    /// Stop scanning for devices
    @objc public func stopScan() {
        guard isScanning else { return }
        isScanning = false
        bleManager.xy_stopScanBleDevice()
    }

    /// Connect to a device
    /// - Parameter device: The XYGDevice to connect to
    @objc public func connect(to device: XYGDevice) {
        connectionState = .connecting
        connectedDevice = device
        delegate?.centralManager?(self, didChangeState: .connecting)
        bleManager.xy_connectBleDevice(device.peripheral)
    }

    /// Connect to a peripheral directly (for backward compatibility)
    @objc public func connect(_ peripheral: CBPeripheral) {
        let device = discoveredDevices.first(where: { $0.peripheral.identifier == peripheral.identifier })
            ?? XYGDevice(peripheral: peripheral)
        connect(to: device)
    }

    /// Disconnect from the current device
    @objc public func disconnect() {
        connectionState = .disconnecting
        delegate?.centralManager?(self, didChangeState: .disconnecting)

        if let device = connectedDevice {
            bleManager.xy_cancelConnectBleDevice(device.peripheral)
        } else {
            bleManager.xy_cancelAllConnect()
        }

        connectedDevice = nil
        connectionState = .disconnected
        delegate?.centralManager?(self, didChangeState: .disconnected)
    }

    /// Check if a device is currently connected
    @objc public var isConnected: Bool {
        return bleManager.xy_isConnectBleDevice()
    }

    /// Get the underlying XYBleManager for direct command access
    @objc public var xyBleManager: XYBleManager {
        return bleManager
    }
}

// MARK: - Notification Names

public extension Notification.Name {
    static let xyBleDidReceiveResponse = Notification.Name("xyBleDidReceiveResponse")
    static let xyBleDidReceiveOriginalData = Notification.Name("xyBleDidReceiveOriginalData")
}
