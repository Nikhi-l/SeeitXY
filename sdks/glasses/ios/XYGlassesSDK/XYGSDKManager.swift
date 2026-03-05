//
//  XYGSDKManager.swift
//  XYGlassesSDK
//
//  SDK manager providing device control and data access.
//  Wraps XYBleManager commands from XingYiGlassesSDK.
//

import Foundation
import CoreBluetooth

// MARK: - Delegate Protocol

/// Delegate protocol for SDK manager events
@objc public protocol XYGSDKManagerDelegate: AnyObject {

    /// Called when battery status is updated
    @objc optional func sdkManager(_ manager: XYGSDKManager, didUpdateBattery info: XYGBatteryInfo)

    /// Called when device version is received
    @objc optional func sdkManager(_ manager: XYGSDKManager, didReceiveVersion version: XYGDeviceVersion)

    /// Called when storage info is received
    @objc optional func sdkManager(_ manager: XYGSDKManager, didReceiveStorage info: XYGStorageInfo)

    /// Called when media settings are received
    @objc optional func sdkManager(_ manager: XYGSDKManager, didReceiveMediaSettings data: [String: Any])

    /// Called when AI photo data is received (from sendAiph command)
    @objc optional func sdkManager(_ manager: XYGSDKManager, didReceiveAIChatImage imageData: Data)

    /// Called when a generic BLE response is received
    @objc optional func sdkManager(_ manager: XYGSDKManager, didReceiveResponse cmd: String, status: String, data: [String: Any]?)
}

// MARK: - Result Types

/// Result type for async operations
public typealias XYGResult<T> = Result<T, Error>

/// Generic completion handler
public typealias XYGCompletion<T> = (XYGResult<T>) -> Void

/// Simple success/failure completion
public typealias XYGStatusCompletion = (Bool, Error?) -> Void

// MARK: - SDK Manager

/// Manages device commands for XY K900 smart glasses.
/// All commands go through XYBleManager's send* methods.
/// Responses arrive via receiveDataBlock (XYBleRespondModel).
@objc public class XYGSDKManager: NSObject {

    // MARK: - Singleton

    /// Shared instance
    @objc public static let shared = XYGSDKManager()

    // MARK: - Properties

    /// Delegate for receiving events
    @objc public weak var delegate: XYGSDKManagerDelegate?

    /// Enable debug logging
    @objc public var debugEnabled: Bool = false {
        didSet {
            bleManager.xy_startLog(debugEnabled)
        }
    }

    // MARK: - Private Properties

    private let bleManager: XYBleManager
    private var pendingCallbacks: [String: Any] = [:]

    // MARK: - Initialization

    private override init() {
        self.bleManager = XYBleManager.sharedInstance()
        super.init()
        setupResponseHandler()
    }

    private func setupResponseHandler() {
        // Listen for BLE responses forwarded from XYGCentralManager
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleBleResponse(_:)),
            name: .xyBleDidReceiveResponse,
            object: nil
        )
    }

    @objc private func handleBleResponse(_ notification: Notification) {
        guard let model = notification.userInfo?["model"] as? XYBleRespondModel else { return }

        let cmd = model.cmd ?? ""
        let status = model.status ?? ""
        let data = model.data as? [String: Any] ?? [:]

        if debugEnabled {
            NSLog("XYGSDKManager: cmd=%@, status=%@, data=%@", cmd, status, data)
        }

        // Route response to appropriate handler
        switch cmd {
        case "battery":
            handleBatteryResponse(data)
        case "version":
            handleVersionResponse(data)
        case "storage":
            handleStorageResponse(data)
        case "media_settings":
            delegate?.sdkManager?(self, didReceiveMediaSettings: data)
        case "aiph":
            // AI photo response — image data comes via file callback
            break
        default:
            delegate?.sdkManager?(self, didReceiveResponse: cmd, status: status, data: data)
        }

        // Execute pending callback if any
        if let callback = pendingCallbacks.removeValue(forKey: cmd) {
            if let cb = callback as? (Bool, Error?) -> Void {
                cb(status == "ok" || status == "success" || status == "0", nil)
            }
        }
    }

    // MARK: - Response Handlers

    private func handleBatteryResponse(_ data: [String: Any]) {
        let level = data["level"] as? Int ?? data["vol"] as? Int ?? 0
        let charging = data["charging"] as? Bool ?? false
        let info = XYGBatteryInfo(level: level, isCharging: charging)
        delegate?.sdkManager?(self, didUpdateBattery: info)
    }

    private func handleVersionResponse(_ data: [String: Any]) {
        let hw = data["hardware"] as? String ?? data["hw"] as? String ?? ""
        let fw = data["firmware"] as? String ?? data["fw"] as? String ?? ""
        let sw = data["software"] as? String ?? data["sw"] as? String ?? ""
        let proto = data["protocol"] as? String ?? data["proto"] as? String ?? ""
        let version = XYGDeviceVersion(hardware: hw, firmware: fw, software: sw, protocol: proto)
        delegate?.sdkManager?(self, didReceiveVersion: version)
    }

    private func handleStorageResponse(_ data: [String: Any]) {
        let total = data["total"] as? Int ?? 0
        let used = data["used"] as? Int ?? 0
        let info = XYGStorageInfo(totalMB: total, usedMB: used)
        delegate?.sdkManager?(self, didReceiveStorage: info)
    }

    // MARK: - Device Control

    /// Get device battery status
    @objc public func getBattery() {
        bleManager.sendGetBatteryVol()
    }

    /// Get device version information
    @objc public func getVersionInfo() {
        bleManager.sendGetSystemVersion()
    }

    /// Get storage information
    @objc public func getStorageInfo() {
        bleManager.sendGetStorageInfo()
    }

    /// Get system status (check if ready)
    @objc public func getSystemStatus() {
        bleManager.sendGetSystemStatus()
    }

    /// Sync device time with phone
    @objc public func syncTime() {
        bleManager.sendSetTime()
    }

    /// Send heartbeat to keep connection alive
    @objc public func sendHeartbeat() {
        bleManager.openHeart()
    }

    /// Shutdown the device
    @objc public func shutdown() {
        bleManager.shutDevice()
    }

    /// Reboot the device
    @objc public func reboot() {
        bleManager.rebootDevice()
    }

    // MARK: - Camera / Media Control

    /// Take a single photo
    /// - Parameter name: Photo name in format "20241126162655" (optional, auto-generated if nil)
    @objc public func takePhoto(name: String? = nil) {
        let photoName = name ?? Self.generateMediaName()
        bleManager.sendTakePhoto(photoName)
    }

    /// Start continuous photo capture
    @objc public func startContinuousPhoto() {
        bleManager.sendContinuePhoto()
    }

    /// Start video recording
    /// - Parameter name: Video name (optional, auto-generated if nil)
    @objc public func startVideoRecord(name: String? = nil) {
        let videoName = name ?? Self.generateMediaName()
        bleManager.sendVideoRecord(videoName)
    }

    /// Stop video recording
    @objc public func stopVideoRecord() {
        bleManager.sendStopVideoRecord()
    }

    /// Start audio recording
    /// - Parameter name: Audio name (optional, auto-generated if nil)
    @objc public func startAudioRecord(name: String? = nil) {
        let audioName = name ?? Self.generateMediaName()
        bleManager.sendAudioRecord(audioName)
    }

    /// Stop audio recording
    @objc public func stopAudioRecord() {
        bleManager.sendStopAudioRecord()
    }

    /// Trigger AI photo capture (for AI vision analysis)
    @objc public func captureAIPhoto() {
        bleManager.sendAiph()
    }

    /// Get multimedia settings
    @objc public func getMediaSettings() {
        bleManager.sendGetMediaSettings()
    }

    /// Set photo resolution
    @objc public func setPhotoResolution(_ resolution: XYPhotoArgumentType) {
        bleManager.sendSetPhotoParam(resolution)
    }

    /// Set video parameters
    @objc public func setVideoParams(size: XYVideoArgumentSizeType, quality: XYVideoArgumentQualityType, duration: XYVideoArgumentDurationType) {
        bleManager.sendSetVideoParam(size, videoArgumentQualityType: quality, videoArgumentDurationType: duration)
    }

    /// Set audio recording duration
    @objc public func setAudioDuration(_ duration: XYAudioArgumentDurationType) {
        bleManager.sendSetAudioParam(duration)
    }

    // MARK: - WiFi Control

    /// Open WiFi hotspot on glasses
    @objc public func openWiFiHotspot() {
        bleManager.requestServerOpenHotspot()
    }

    /// Close WiFi hotspot
    @objc public func closeWiFiHotspot() {
        bleManager.closeHotspot()
    }

    /// Send WiFi STA credentials to glasses (for connecting glasses to a WiFi network)
    @objc public func setWiFiSTA(ssid: String, password: String, ip: String) {
        bleManager.sendWifiSTA(ssid, pwd: password, ip: ip)
    }

    /// Set WiFi switch (enable/disable WiFi on glasses)
    @objc public func setWiFiSwitch(ssid: String, password: String, enabled: Bool) {
        bleManager.sendWifiWfop(ssid, pwd: password, isOn: enabled)
    }

    // MARK: - File Transfer

    /// Request file transfer from glasses
    @objc public func requestFileTransfer(type: XYFileType) {
        bleManager.askFile(type)
    }

    /// Report that a file has been received
    @objc public func reportFileReceived(type: XYFileType, fileName: String) {
        bleManager.sendFileRecv(type, fileName: fileName)
    }

    /// Clear all media of a specific type
    @objc public func clearAllMedia(type: XYFileType) {
        bleManager.sendClearAllMedia(type)
    }

    // MARK: - AI / Voice Control

    /// Sync AI status with glasses (start/chat/stop indicators on glasses display)
    @objc public func setAIStatus(_ status: XYAIStatusType) {
        bleManager.sendSound(status)
    }

    /// Wake up the glasses
    @objc public func wakeUp() {
        bleManager.sendWakeUp()
    }

    /// Get wearing state
    @objc public func getWearState() {
        bleManager.sendGetWearState()
    }

    /// Get BT connection state
    @objc public func getBTConnectionState() {
        bleManager.sendGetBTConnectState()
    }

    // MARK: - Settings

    /// Set BT Bluetooth name
    @objc public func setBTName(_ name: String) {
        bleManager.sendSetBTName(name)
    }

    /// Get smart interaction switch states
    @objc public func getSmartSwitchStates() {
        bleManager.sendSwst()
    }

    /// Set smart interaction switch
    /// - Parameters:
    ///   - type: Switch type (1=wear detect, 2=photo prompt, 3=video prompt, 4=audio prompt,
    ///           5=button wake, 6=touch, 7=flash LED, 8=voice wake)
    ///   - enabled: Whether to enable
    @objc public func setSmartSwitch(type: Int, enabled: Bool) {
        bleManager.sendSetSwit(type, isOn: enabled)
    }

    /// Set image algorithm on/off
    @objc public func setImageAlgorithm(enabled: Bool) {
        bleManager.sendSetPhoalg(enabled)
    }

    /// Set video EIS (electronic image stabilization) on/off
    @objc public func setVideoEIS(enabled: Bool) {
        bleManager.sendSetVdoeis(enabled)
    }

    /// Get image algorithm and video EIS switch status
    @objc public func getAlgorithmAndEISStatus() {
        bleManager.sendAlgeis()
    }

    /// Send custom hex command
    @objc public func sendCustomCommand(_ hexString: String) {
        bleManager.sendCustomHexCode(hexString)
    }

    // MARK: - Helpers

    /// Generate a media name in the format "YYYYMMDDHHmmss"
    private static func generateMediaName() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyyMMddHHmmss"
        return formatter.string(from: Date())
    }
}
