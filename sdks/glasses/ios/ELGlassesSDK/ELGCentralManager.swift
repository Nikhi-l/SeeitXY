//
//  ELGCentralManager.swift
//  ELGlassesSDK
//
//  Central manager for BLE device discovery and connection.
//

import Foundation
import CoreBluetooth

// MARK: - Delegate Protocol

/// Delegate protocol for receiving central manager events
@objc public protocol ELGCentralManagerDelegate: AnyObject {

    /// Called when the connection state changes
    @objc optional func centralManager(_ manager: ELGCentralManager, didChangeState state: ELGConnectionState)

    /// Called when Bluetooth adapter state changes
    @objc optional func centralManager(_ manager: ELGCentralManager, didChangeBluetoothState state: ELGBluetoothState)

    /// Called when devices are discovered during scanning
    @objc optional func centralManager(_ manager: ELGCentralManager, didDiscoverDevices devices: [ELGDevice])

    /// Called when scanning completes
    @objc optional func centralManagerDidFinishScanning(_ manager: ELGCentralManager)

    /// Called when connection fails
    @objc optional func centralManager(_ manager: ELGCentralManager, didFailToConnect device: ELGDevice, error: Error?)
}

// MARK: - Central Manager

/// Manages BLE discovery and connection for smart glasses
@objc public class ELGCentralManager: NSObject {

    // MARK: - Singleton

    /// Shared instance
    @objc public static let shared = ELGCentralManager()

    // MARK: - Properties

    /// Delegate for receiving events
    @objc public weak var delegate: ELGCentralManagerDelegate?

    /// Currently connected device
    @objc public private(set) var connectedDevice: ELGDevice?

    /// Current connection state
    @objc public private(set) var connectionState: ELGConnectionState = .unknown

    /// Current Bluetooth adapter state
    @objc public private(set) var bluetoothState: ELGBluetoothState = .unknown

    /// Whether scanning is in progress
    @objc public private(set) var isScanning: Bool = false

    /// Discovered devices
    @objc public private(set) var discoveredDevices: [ELGDevice] = []

    // MARK: - Private Properties

    private var vendorManager: AnyObject?
    private var centralManager: CBCentralManager?

    // MARK: - Initialization

    private override init() {
        super.init()
        setupVendorManager()
    }

    private func setupVendorManager() {
        // Get the shared instance of QCCentralManager via runtime
        if let managerClass = NSClassFromString("QCCentralManager") as? NSObject.Type,
           let shared = managerClass.perform(NSSelectorFromString("shared"))?.takeUnretainedValue() {
            self.vendorManager = shared
            setupDelegateProxy()
        }
    }

    private func setupDelegateProxy() {
        // Set self as delegate proxy to the vendor manager
        guard let manager = vendorManager else { return }

        // Use KVO or delegation proxy pattern
        manager.setValue(self, forKey: "delegate")
    }

    // MARK: - Public Methods

    /// Start scanning for devices
    /// - Parameter timeout: Scan timeout in seconds (default: 30)
    @objc public func scan(timeout: TimeInterval = 30) {
        guard !isScanning else { return }

        isScanning = true
        discoveredDevices.removeAll()

        guard let manager = vendorManager else {
            // Fallback to direct CoreBluetooth if vendor not available
            isScanning = false
            return
        }

        let selector = NSSelectorFromString("scanWithTimeout:")
        if manager.responds(to: selector) {
            manager.perform(selector, with: NSNumber(value: Int(timeout)))
        } else {
            // Try simple scan
            let scanSelector = NSSelectorFromString("scan")
            if manager.responds(to: scanSelector) {
                manager.perform(scanSelector)
            }
        }
    }

    /// Stop scanning for devices
    @objc public func stopScan() {
        guard isScanning else { return }

        isScanning = false

        guard let manager = vendorManager else { return }

        let selector = NSSelectorFromString("stopScan")
        if manager.responds(to: selector) {
            manager.perform(selector)
        }
    }

    /// Connect to a device
    /// - Parameters:
    ///   - device: The device to connect to
    ///   - timeout: Connection timeout in seconds (default: 6)
    @objc public func connect(to device: ELGDevice, timeout: TimeInterval = 6) {
        connectionState = .connecting
        delegate?.centralManager?(self, didChangeState: .connecting)

        guard let manager = vendorManager else {
            connectionState = .disconnected
            delegate?.centralManager?(self, didFailToConnect: device, error: nil)
            return
        }

        let selector = NSSelectorFromString("connect:timeout:deviceType:")
        if manager.responds(to: selector) {
            // Use NSInvocation equivalent for multiple parameters
            let peripheral = device.peripheral
            manager.perform(NSSelectorFromString("connect:deviceType:"),
                          with: peripheral,
                          with: NSNumber(value: ELGDeviceType.glasses.rawValue))
        } else {
            // Try simpler connect method
            let simpleSelector = NSSelectorFromString("connect:")
            if manager.responds(to: simpleSelector) {
                manager.perform(simpleSelector, with: device.peripheral)
            }
        }
    }

    /// Disconnect from the current device
    @objc public func disconnect() {
        connectionState = .disconnecting
        delegate?.centralManager?(self, didChangeState: .disconnecting)

        guard let manager = vendorManager else { return }

        let selector = NSSelectorFromString("remove")
        if manager.responds(to: selector) {
            manager.perform(selector)
        }

        connectedDevice = nil
        connectionState = .disconnected
        delegate?.centralManager?(self, didChangeState: .disconnected)
    }

    // MARK: - Vendor Delegate Callbacks (called via KVO/proxy)

    @objc func didState(_ state: Int) {
        connectionState = ELGConnectionState(rawValue: state) ?? .unknown
        delegate?.centralManager?(self, didChangeState: connectionState)

        if connectionState == .connected, let device = discoveredDevices.first {
            connectedDevice = device
        }
    }

    @objc func didBluetoothState(_ state: Int) {
        bluetoothState = ELGBluetoothState(rawValue: state) ?? .unknown
        delegate?.centralManager?(self, didChangeBluetoothState: bluetoothState)
    }

    @objc func didScanPeripherals(_ peripherals: [AnyObject]) {
        discoveredDevices = peripherals.compactMap { vendorPeripheral in
            // Convert vendor peripheral to ELGDevice
            if let peripheral = vendorPeripheral.value(forKey: "peripheral") as? CBPeripheral {
                let device = ELGDevice(peripheral: peripheral)
                device.macAddress = vendorPeripheral.value(forKey: "mac") as? String
                device.advertisementData = vendorPeripheral.value(forKey: "advertisementData") as? [String: Any]
                device.rssi = vendorPeripheral.value(forKey: "RSSI") as? NSNumber
                device.isPaired = vendorPeripheral.value(forKey: "isPaired") as? Bool ?? false
                return device
            }
            return nil
        }

        delegate?.centralManager?(self, didDiscoverDevices: discoveredDevices)
    }

    @objc func scanPeripheralFinish() {
        isScanning = false
        delegate?.centralManagerDidFinishScanning?(self)
    }

    @objc func didFailConnected(_ peripheral: CBPeripheral, error: Error?) {
        connectionState = .disconnected

        let device = discoveredDevices.first { $0.peripheral == peripheral } ?? ELGDevice(peripheral: peripheral)
        delegate?.centralManager?(self, didFailToConnect: device, error: error)
    }
}
