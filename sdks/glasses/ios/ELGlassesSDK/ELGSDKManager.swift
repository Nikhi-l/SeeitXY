//
//  ELGSDKManager.swift
//  ELGlassesSDK
//
//  SDK manager providing device control and data access.
//

import Foundation
import CoreBluetooth

// MARK: - Delegate Protocol

/// Delegate protocol for SDK manager events
@objc public protocol ELGSDKManagerDelegate: AnyObject {

    /// Called when battery status is updated
    @objc optional func sdkManager(_ manager: ELGSDKManager, didUpdateBattery info: ELGBatteryInfo)

    /// Called when media count is updated
    @objc optional func sdkManager(_ manager: ELGSDKManager, didUpdateMedia stats: ELGMediaStats)

    /// Called when WiFi upgrade progress updates
    @objc optional func sdkManager(_ manager: ELGSDKManager, didUpdateWiFiUpgradeProgress download: Int, upgrade1: Int, upgrade2: Int)

    /// Called when WiFi upgrade completes
    @objc optional func sdkManager(_ manager: ELGSDKManager, didFinishWiFiUpgrade success: Bool)

    /// Called when AI chat image data is received
    @objc optional func sdkManager(_ manager: ELGSDKManager, didReceiveAIChatImage imageData: Data)
}

// MARK: - Result Types

/// Result type for async operations
public typealias ELGResult<T> = Result<T, Error>

/// Generic completion handler
public typealias ELGCompletion<T> = (ELGResult<T>) -> Void

/// Simple success/failure completion
public typealias ELGStatusCompletion = (Bool, Error?) -> Void

// MARK: - SDK Manager

/// Manages device commands and data retrieval for smart glasses
@objc public class ELGSDKManager: NSObject {

    // MARK: - Singleton

    /// Shared instance
    @objc public static let shared = ELGSDKManager()

    // MARK: - Properties

    /// Delegate for receiving events
    @objc public weak var delegate: ELGSDKManagerDelegate?

    /// Enable debug logging
    @objc public var debugEnabled: Bool = false {
        didSet {
            vendorManager?.setValue(debugEnabled, forKey: "debug")
        }
    }

    // MARK: - Private Properties

    private var vendorManager: AnyObject?
    private var vendorCmdCreator: AnyClass?

    // MARK: - Initialization

    private override init() {
        super.init()
        setupVendorSDK()
    }

    private func setupVendorSDK() {
        // Get QCSDKManager
        if let managerClass = NSClassFromString("QCSDKManager") as? NSObject.Type,
           let shared = managerClass.perform(NSSelectorFromString("shareInstance"))?.takeUnretainedValue() {
            self.vendorManager = shared
            shared.setValue(self, forKey: "delegate")
        }

        // Get QCSDKCmdCreator class
        vendorCmdCreator = NSClassFromString("QCSDKCmdCreator")
    }

    // MARK: - Device Control

    /// Get device battery status
    @objc public func getBattery(completion: @escaping (ELGBatteryInfo?, Error?) -> Void) {
        guard let cmdClass = vendorCmdCreator else {
            completion(nil, NSError(domain: "ELGlassesSDK", code: -1, userInfo: [NSLocalizedDescriptionKey: "SDK not initialized"]))
            return
        }

        let selector = NSSelectorFromString("getDeviceBattery:fail:")

        typealias SuccessBlock = @convention(block) (Int, Bool) -> Void
        typealias FailBlock = @convention(block) () -> Void

        let success: SuccessBlock = { level, charging in
            let info = ELGBatteryInfo(level: level, isCharging: charging)
            completion(info, nil)
        }

        let fail: FailBlock = {
            completion(nil, NSError(domain: "ELGlassesSDK", code: -2, userInfo: [NSLocalizedDescriptionKey: "Failed to get battery"]))
        }

        // Invoke via NSInvocation pattern
        let method = class_getClassMethod(cmdClass, selector)
        if method != nil {
            (cmdClass as AnyObject).perform(selector, with: success, with: fail)
        }
    }

    /// Get device version information
    @objc public func getVersionInfo(completion: @escaping (ELGDeviceVersion?, Error?) -> Void) {
        guard let cmdClass = vendorCmdCreator else {
            completion(nil, NSError(domain: "ELGlassesSDK", code: -1, userInfo: [NSLocalizedDescriptionKey: "SDK not initialized"]))
            return
        }

        let selector = NSSelectorFromString("getDeviceVersionInfoSuccess:fail:")

        typealias SuccessBlock = @convention(block) (String, String, String, String) -> Void
        typealias FailBlock = @convention(block) () -> Void

        let success: SuccessBlock = { hw, fw, sw, proto in
            let version = ELGDeviceVersion(hardware: hw, firmware: fw, software: sw, protocol: proto)
            completion(version, nil)
        }

        let fail: FailBlock = {
            completion(nil, NSError(domain: "ELGlassesSDK", code: -2, userInfo: [NSLocalizedDescriptionKey: "Failed to get version"]))
        }

        (cmdClass as AnyObject).perform(selector, with: success, with: fail)
    }

    /// Get media statistics
    @objc public func getMediaStats(completion: @escaping (ELGMediaStats?, Error?) -> Void) {
        guard let cmdClass = vendorCmdCreator else {
            completion(nil, NSError(domain: "ELGlassesSDK", code: -1, userInfo: [NSLocalizedDescriptionKey: "SDK not initialized"]))
            return
        }

        let selector = NSSelectorFromString("getDeviceMedia:fail:")

        typealias SuccessBlock = @convention(block) (Int, Int, Int, Int) -> Void
        typealias FailBlock = @convention(block) () -> Void

        let success: SuccessBlock = { photos, videos, audios, size in
            let stats = ELGMediaStats(photos: photos, videos: videos, audios: audios, totalSize: size)
            completion(stats, nil)
        }

        let fail: FailBlock = {
            completion(nil, NSError(domain: "ELGlassesSDK", code: -2, userInfo: [NSLocalizedDescriptionKey: "Failed to get media stats"]))
        }

        (cmdClass as AnyObject).perform(selector, with: success, with: fail)
    }

    /// Sync device time with phone
    @objc public func syncTime(completion: @escaping ELGStatusCompletion) {
        guard let cmdClass = vendorCmdCreator else {
            completion(false, NSError(domain: "ELGlassesSDK", code: -1, userInfo: [NSLocalizedDescriptionKey: "SDK not initialized"]))
            return
        }

        let selector = NSSelectorFromString("setupDeviceDateTime:")

        typealias CompletionBlock = @convention(block) (Bool, Error?) -> Void

        let callback: CompletionBlock = { success, error in
            completion(success, error)
        }

        (cmdClass as AnyObject).perform(selector, with: callback)
    }

    /// Delete all media on the device
    @objc public func deleteAllMedia(completion: @escaping ELGStatusCompletion) {
        guard let cmdClass = vendorCmdCreator else {
            completion(false, NSError(domain: "ELGlassesSDK", code: -1, userInfo: [NSLocalizedDescriptionKey: "SDK not initialized"]))
            return
        }

        let selector = NSSelectorFromString("deleleteAllMediasSuccess:fail:")

        typealias SuccessBlock = @convention(block) () -> Void
        typealias FailBlock = @convention(block) () -> Void

        let success: SuccessBlock = {
            completion(true, nil)
        }

        let fail: FailBlock = {
            completion(false, NSError(domain: "ELGlassesSDK", code: -2, userInfo: [NSLocalizedDescriptionKey: "Failed to delete media"]))
        }

        (cmdClass as AnyObject).perform(selector, with: success, with: fail)
    }

    /// Get device MAC address
    @objc public func getMacAddress(completion: @escaping (String?, Error?) -> Void) {
        guard let cmdClass = vendorCmdCreator else {
            completion(nil, NSError(domain: "ELGlassesSDK", code: -1, userInfo: [NSLocalizedDescriptionKey: "SDK not initialized"]))
            return
        }

        let selector = NSSelectorFromString("getDeviceMacAddressSuccess:fail:")

        typealias SuccessBlock = @convention(block) (String?) -> Void
        typealias FailBlock = @convention(block) () -> Void

        let success: SuccessBlock = { mac in
            completion(mac, nil)
        }

        let fail: FailBlock = {
            completion(nil, NSError(domain: "ELGlassesSDK", code: -2, userInfo: [NSLocalizedDescriptionKey: "Failed to get MAC address"]))
        }

        (cmdClass as AnyObject).perform(selector, with: success, with: fail)
    }

    // MARK: - WiFi Control

    /// Open WiFi with specified mode
    @objc public func openWiFi(completion: @escaping (String?, String?, Error?) -> Void) {
        guard let cmdClass = vendorCmdCreator else {
            completion(nil, nil, NSError(domain: "ELGlassesSDK", code: -1, userInfo: [NSLocalizedDescriptionKey: "SDK not initialized"]))
            return
        }

        let selector = NSSelectorFromString("openWifiWithMode:success:fail:")

        typealias SuccessBlock = @convention(block) (String, String) -> Void
        typealias FailBlock = @convention(block) (Int) -> Void

        let success: SuccessBlock = { ssid, password in
            completion(ssid, password, nil)
        }

        let fail: FailBlock = { errorCode in
            completion(nil, nil, NSError(domain: "ELGlassesSDK", code: errorCode, userInfo: [NSLocalizedDescriptionKey: "Failed to open WiFi"]))
        }

        // Mode 0 = default
        (cmdClass as AnyObject).perform(selector, with: NSNumber(value: 0), with: success, with: fail)
    }

    /// Get WiFi IP address
    @objc public func getWiFiIPAddress(completion: @escaping (String?, Error?) -> Void) {
        guard let cmdClass = vendorCmdCreator else {
            completion(nil, NSError(domain: "ELGlassesSDK", code: -1, userInfo: [NSLocalizedDescriptionKey: "SDK not initialized"]))
            return
        }

        let selector = NSSelectorFromString("getDeviceWifiIPSuccess:failed:")

        typealias SuccessBlock = @convention(block) (String?) -> Void
        typealias FailBlock = @convention(block) () -> Void

        let success: SuccessBlock = { ip in
            completion(ip, nil)
        }

        let fail: FailBlock = {
            completion(nil, NSError(domain: "ELGlassesSDK", code: -2, userInfo: [NSLocalizedDescriptionKey: "Failed to get WiFi IP"]))
        }

        (cmdClass as AnyObject).perform(selector, with: success, with: fail)
    }

    // MARK: - Voice Control

    /// Enable or disable voice wakeup
    @objc public func setVoiceWakeup(enabled: Bool, completion: @escaping ELGStatusCompletion) {
        guard let cmdClass = vendorCmdCreator else {
            completion(false, NSError(domain: "ELGlassesSDK", code: -1, userInfo: [NSLocalizedDescriptionKey: "SDK not initialized"]))
            return
        }

        let selector = NSSelectorFromString("setVoiceWakeup:finished:")

        typealias CompletionBlock = @convention(block) (Bool, Error?, Any?) -> Void

        let callback: CompletionBlock = { success, error, _ in
            completion(success, error)
        }

        (cmdClass as AnyObject).perform(selector, with: NSNumber(value: enabled), with: callback)
    }

    /// Send voice heartbeat to keep feature alive
    @objc public func sendVoiceHeartbeat(completion: @escaping ELGStatusCompletion) {
        guard let cmdClass = vendorCmdCreator else {
            completion(false, NSError(domain: "ELGlassesSDK", code: -1, userInfo: [NSLocalizedDescriptionKey: "SDK not initialized"]))
            return
        }

        let selector = NSSelectorFromString("sendVoiceHeartbeatWithFinished:")

        typealias CompletionBlock = @convention(block) (Bool, Error?) -> Void

        let callback: CompletionBlock = { success, error in
            completion(success, error)
        }

        (cmdClass as AnyObject).perform(selector, with: callback)
    }

    // MARK: - Volume Control

    /// Get current volume settings
    @objc public func getVolume(completion: @escaping (ELGVolumeInfo?, Error?) -> Void) {
        guard let cmdClass = vendorCmdCreator else {
            completion(nil, NSError(domain: "ELGlassesSDK", code: -1, userInfo: [NSLocalizedDescriptionKey: "SDK not initialized"]))
            return
        }

        let selector = NSSelectorFromString("getVolumeWithFinished:")

        typealias CompletionBlock = @convention(block) (Bool, Error?, Any?) -> Void

        let callback: CompletionBlock = { success, error, result in
            if success, let volumeData = result {
                // Parse vendor volume model
                let info = ELGVolumeInfo()
                // Extract values via reflection
                let mirror = Mirror(reflecting: volumeData)
                for child in mirror.children {
                    switch child.label {
                    case "mediaVolume":
                        info.mediaVolume = child.value as? Int ?? 50
                    case "callVolume":
                        info.callVolume = child.value as? Int ?? 50
                    case "notificationVolume":
                        info.notificationVolume = child.value as? Int ?? 50
                    default:
                        break
                    }
                }
                completion(info, nil)
            } else {
                completion(nil, error)
            }
        }

        (cmdClass as AnyObject).perform(selector, with: callback)
    }

    // MARK: - Peripheral Management

    /// Add a peripheral to the SDK
    @objc public func addPeripheral(_ peripheral: CBPeripheral, completion: @escaping (Bool) -> Void) {
        guard let manager = vendorManager else {
            completion(false)
            return
        }

        let selector = NSSelectorFromString("addPeripheral:finished:")

        typealias CompletionBlock = @convention(block) (Bool) -> Void

        let callback: CompletionBlock = { success in
            completion(success)
        }

        manager.perform(selector, with: peripheral, with: callback)
    }

    /// Remove a peripheral from the SDK
    @objc public func removePeripheral(_ peripheral: CBPeripheral) {
        guard let manager = vendorManager else { return }

        let selector = NSSelectorFromString("removePeripheral:")
        manager.perform(selector, with: peripheral)
    }

    /// Remove all peripherals
    @objc public func removeAllPeripherals() {
        guard let manager = vendorManager else { return }

        let selector = NSSelectorFromString("removeAllPeripheral")
        manager.perform(selector)
    }

    // MARK: - Delegate Callbacks

    @objc func didUpdateBatteryLevel(_ battery: Int, charging: Bool) {
        let info = ELGBatteryInfo(level: battery, isCharging: charging)
        delegate?.sdkManager?(self, didUpdateBattery: info)
    }

    @objc func didUpdateMedia(photoCount: Int, videoCount: Int, audioCount: Int, type: Int) {
        let stats = ELGMediaStats(photos: photoCount, videos: videoCount, audios: audioCount, totalSize: 0)
        delegate?.sdkManager?(self, didUpdateMedia: stats)
    }

    @objc func didUpdateWiFiUpgradeProgress(download: Int, upgrade1: Int, upgrade2: Int) {
        delegate?.sdkManager?(self, didUpdateWiFiUpgradeProgress: download, upgrade1: upgrade1, upgrade2: upgrade2)
    }

    @objc func didReceiveWiFiUpgradeResult(_ success: Bool) {
        delegate?.sdkManager?(self, didFinishWiFiUpgrade: success)
    }

    @objc func didReceiveAIChatImageData(_ imageData: Data) {
        delegate?.sdkManager?(self, didReceiveAIChatImage: imageData)
    }
}
