//
//  ELRManager.swift
//  ELRingSDK
//
//  Central manager for smart ring BLE operations.
//

import Foundation
import CoreBluetooth

// MARK: - Delegate Protocol

/// Delegate protocol for receiving ring manager events
@objc public protocol ELRManagerDelegate: AnyObject {

    /// Called when Bluetooth state changes
    @objc optional func ringManager(_ manager: ELRManager, didChangeBluetoothState state: ELRBluetoothState)

    /// Called when a device is discovered during scanning
    @objc optional func ringManager(_ manager: ELRManager, didDiscoverDevice device: ELRDevice)

    /// Called when device connects
    @objc optional func ringManagerDidConnect(_ manager: ELRManager)

    /// Called when device disconnects
    @objc optional func ringManagerDidDisconnect(_ manager: ELRManager)

    /// Called when battery info is updated
    @objc optional func ringManager(_ manager: ELRManager, didUpdateBattery battery: ELRBatteryInfo)

    /// Called when heart rate data is received
    @objc optional func ringManager(_ manager: ELRManager, didReceiveHeartRate record: ELRHeartRateRecord)

    /// Called when blood pressure data is received
    @objc optional func ringManager(_ manager: ELRManager, didReceiveBloodPressure record: ELRBloodPressureRecord)

    /// Called when sleep data is received
    @objc optional func ringManager(_ manager: ELRManager, didReceiveSleep record: ELRSleepRecord)

    /// Called when activity data is received
    @objc optional func ringManager(_ manager: ELRManager, didReceiveActivity record: ELRActivityRecord)

    /// Called when daily activity summary is received
    @objc optional func ringManager(_ manager: ELRManager, didReceiveDailyActivity activity: ELRDailyActivity)
}

// MARK: - Ring Manager

/// Central manager for smart ring BLE operations
@objc public class ELRManager: NSObject {

    // MARK: - Singleton

    /// Shared instance
    @objc public static let shared = ELRManager()

    // MARK: - Properties

    /// Delegate for receiving events
    @objc public weak var delegate: ELRManagerDelegate?

    /// Currently connected device
    @objc public private(set) var connectedDevice: ELRDevice?

    /// Current Bluetooth state
    @objc public private(set) var bluetoothState: ELRBluetoothState = .unknown

    /// Whether scanning is in progress
    @objc public private(set) var isScanning: Bool = false

    /// Whether connected to a device
    @objc public var isConnected: Bool {
        return vendorBle?.value(forKey: "isConnect") as? Bool ?? false
    }

    /// Discovered devices during scan
    @objc public private(set) var discoveredDevices: [ELRDevice] = []

    // MARK: - Private Properties

    private var vendorBle: AnyObject?
    private var scanCompletion: (([ELRDevice], ELRError) -> Void)?
    private var connectCompletion: ((Bool, ELRError) -> Void)?

    // MARK: - Initialization

    private override init() {
        super.init()
        setupVendorSDK()
    }

    private func setupVendorSDK() {
        // Get CRPBle.sharedInstance
        if let bleClass = NSClassFromString("CRPBle") as? NSObject.Type,
           let shared = bleClass.perform(NSSelectorFromString("sharedInstance"))?.takeUnretainedValue() {
            self.vendorBle = shared

            // Set ourselves as the delegate
            vendorBle?.setValue(self, forKey: "delegate")
        }
    }

    // MARK: - Scanning

    /// Start scanning for ring devices
    /// - Parameters:
    ///   - duration: Scan duration in seconds
    ///   - progress: Called as devices are discovered
    ///   - completion: Called when scan completes
    @objc public func startScan(duration: TimeInterval = 10,
                                progress: (([ELRDevice]) -> Void)? = nil,
                                completion: (([ELRDevice], ELRError) -> Void)? = nil) {
        guard !isScanning else { return }
        guard let ble = vendorBle else {
            completion?([], .notSupported)
            return
        }

        isScanning = true
        discoveredDevices = []
        scanCompletion = completion

        let progressBlock: @convention(block) (NSArray?) -> Void = { [weak self] discoveries in
            guard let self = self, let discoveries = discoveries else { return }

            var devices: [ELRDevice] = []
            for discovery in discoveries {
                if let discObj = discovery as? NSObject,
                   let peripheral = discObj.value(forKey: "remotePeripheral") as? CBPeripheral {
                    let rssi = discObj.value(forKey: "RSSI") as? NSNumber ?? NSNumber(value: -100)
                    let device = ELRDevice(peripheral: peripheral, rssi: rssi)
                    devices.append(device)
                }
            }

            self.discoveredDevices = devices
            progress?(devices)
        }

        let completionBlock: @convention(block) (NSArray?, Int) -> Void = { [weak self] discoveries, errorCode in
            guard let self = self else { return }
            self.isScanning = false

            var devices: [ELRDevice] = []
            if let discoveries = discoveries {
                for discovery in discoveries {
                    if let discObj = discovery as? NSObject,
                       let peripheral = discObj.value(forKey: "remotePeripheral") as? CBPeripheral {
                        let rssi = discObj.value(forKey: "RSSI") as? NSNumber ?? NSNumber(value: -100)
                        let device = ELRDevice(peripheral: peripheral, rssi: rssi)
                        devices.append(device)
                    }
                }
            }

            self.discoveredDevices = devices
            let error = ELRError(rawValue: errorCode) ?? .none
            self.scanCompletion?(devices, error)
            self.scanCompletion = nil
        }

        let selector = NSSelectorFromString("scanWithDuration:progressHandler:completionHandler:")
        ble.perform(selector, with: NSNumber(value: duration), with: progressBlock, with: completionBlock)
    }

    /// Stop scanning
    @objc public func stopScan() {
        guard isScanning else { return }
        guard let ble = vendorBle else { return }

        isScanning = false
        let selector = NSSelectorFromString("breakScan")
        ble.perform(selector)
    }

    // MARK: - Connection

    /// Connect to a device
    @objc public func connect(to device: ELRDevice, completion: ((Bool, ELRError) -> Void)? = nil) {
        guard let ble = vendorBle else {
            completion?(false, .notSupported)
            return
        }

        guard let peripheral = device.peripheral else {
            completion?(false, .connectionFailed)
            return
        }

        connectCompletion = completion

        let selector = NSSelectorFromString("connect:")
        ble.perform(selector, with: peripheral)
    }

    /// Disconnect from current device
    @objc public func disconnect() {
        guard let ble = vendorBle else { return }

        let selector = NSSelectorFromString("disConnect")
        ble.perform(selector)

        connectedDevice?.isConnected = false
        connectedDevice = nil
    }

    // MARK: - Data Reading

    /// Read step data for a specific day
    /// - Parameter day: Days ago (0 = today, 1 = yesterday, etc.)
    @objc public func readStepData(day: Int) {
        guard let ble = vendorBle else { return }

        let selector = NSSelectorFromString("readStepDataWithDay:")
        ble.perform(selector, with: NSNumber(value: day))
    }

    /// Read sleep data for a specific day
    /// - Parameter day: Days ago (0 = today, 1 = yesterday, etc.)
    @objc public func readSleepData(day: Int) {
        guard let ble = vendorBle else { return }

        let selector = NSSelectorFromString("readSleepDataWithDay:")
        ble.perform(selector, with: NSNumber(value: day))
    }

    /// Read heart rate data for a specific day
    /// - Parameters:
    ///   - day: Days ago (0 = today, 1 = yesterday, etc.)
    ///   - index: Data segment index
    @objc public func readHeartRateData(day: Int, index: Int = 0) {
        guard let ble = vendorBle else { return }

        let selector = NSSelectorFromString("readFullDayHeartsWithDay:i:")
        ble.perform(selector, with: NSNumber(value: day), with: NSNumber(value: index))
    }

    /// Read activity archive data for a specific day
    /// - Parameters:
    ///   - day: Days ago (0 = today, 1 = yesterday, etc.)
    ///   - index: Data segment index
    @objc public func readActivityData(day: Int, index: Int = 0) {
        guard let ble = vendorBle else { return }

        let selector = NSSelectorFromString("readActivityArchiveDataWithDay:i:")
        ble.perform(selector, with: NSNumber(value: day), with: NSNumber(value: index))
    }

    // MARK: - Activity Reminder

    /// Read activity reminder settings
    @objc public func readActivityReminder() {
        guard let ble = vendorBle else { return }

        let selector = NSSelectorFromString("readSitRemindInfo")
        ble.perform(selector)
    }

    /// Send activity reminder settings
    @objc public func sendActivityReminder(_ reminder: ELRActivityReminder) {
        guard let ble = vendorBle else { return }

        // Create vendor reminder model
        if let modelClass = NSClassFromString("CRPActivityReminderModel") as? NSObject.Type {
            let model = modelClass.init()
            model.setValue(reminder.isEnabled, forKey: "open")
            model.setValue(reminder.periodMinutes, forKey: "period")
            model.setValue(reminder.targetSteps, forKey: "steps")
            model.setValue(reminder.startHour, forKey: "startHour")
            model.setValue(reminder.endHour, forKey: "endHour")

            let selector = NSSelectorFromString("sendSitRemindInfo:")
            ble.perform(selector, with: model)
        }
    }

    // MARK: - Device Info

    /// Read device battery level
    @objc public func readBattery() {
        guard let ble = vendorBle else { return }

        let selector = NSSelectorFromString("readBatteryLevel")
        ble.perform(selector)
    }

    /// Read device firmware version
    @objc public func readFirmwareVersion() {
        guard let ble = vendorBle else { return }

        let selector = NSSelectorFromString("readFirmwareVersion")
        ble.perform(selector)
    }
}

// MARK: - Vendor Protocol Conformance

extension ELRManager {

    /// Called when Bluetooth state changes
    @objc public func stateChange(_ central: CBCentralManager) {
        let state: ELRBluetoothState
        switch central.state {
        case .unknown: state = .unknown
        case .resetting: state = .resetting
        case .unsupported: state = .unsupported
        case .unauthorized: state = .unauthorized
        case .poweredOff: state = .poweredOff
        case .poweredOn: state = .poweredOn
        @unknown default: state = .unknown
        }
        bluetoothState = state
        delegate?.ringManager?(self, didChangeBluetoothState: state)
    }

    /// Called when device connects
    @objc public func didConnect() {
        delegate?.ringManagerDidConnect?(self)
        connectCompletion?(true, .none)
        connectCompletion = nil
    }

    /// Called when device is connected and syncing
    @objc public func didSyncing() {
        // Device is syncing after connection
    }

    /// Called when device is fully connected
    @objc public func didConnected() {
        if let peripheral = vendorBle?.value(forKey: "myperipheral") as? CBPeripheral {
            let device = ELRDevice(peripheral: peripheral, rssi: NSNumber(value: 0))
            device.isConnected = true
            connectedDevice = device
        }
        delegate?.ringManagerDidConnect?(self)
    }

    /// Called when device disconnects
    @objc public func didDisconnect() {
        connectedDevice?.isConnected = false
        connectedDevice = nil
        delegate?.ringManagerDidDisconnect?(self)
        connectCompletion?(false, .disconnected)
        connectCompletion = nil
    }

    /// Called when Bluetooth is ready
    @objc public func didBleReady() {
        bluetoothState = .poweredOn
        delegate?.ringManager?(self, didChangeBluetoothState: .poweredOn)
    }
}
