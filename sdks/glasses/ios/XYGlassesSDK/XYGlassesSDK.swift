//
//  XYGlassesSDK.swift
//  XYGlassesSDK
//
//  Smart glasses SDK umbrella file for XY K900.
//  Drop-in replacement for ELGlassesSDK — wraps XingYiGlassesSDK.
//  Import this to get all XYGlassesSDK types.
//

import Foundation

/// XYGlassesSDK version
public let XYGlassesSDKVersion = "1.0.0"

/// XYGlassesSDK namespace
public enum XYGlassesSDK {
    /// SDK version string
    public static var version: String { XYGlassesSDKVersion }

    /// Initialize the SDK — call once at app startup
    public static func initialize() {
        _ = XYGCentralManager.shared
        _ = XYGSDKManager.shared
        _ = XYGMediaDownloader.shared
        NSLog("XYGlassesSDK v%@ initialized (XingYiGlassesSDK v%@)",
              XYGlassesSDKVersion,
              XYBleManager.sharedInstance().xy_sdkVersion() ?? "unknown")
    }
}

// MARK: - Convenience Type Aliases (backward compatible with ELGlassesSDK consumers)

/// Type alias for the central manager
public typealias GlassesCentralManager = XYGCentralManager

/// Type alias for the SDK manager
public typealias GlassesSDKManager = XYGSDKManager

/// Type alias for the media downloader
public typealias GlassesMediaDownloader = XYGMediaDownloader

/// Type alias for the device
public typealias GlassesDevice = XYGDevice

// MARK: - Legacy ELG* aliases (for files that import ELGlassesSDK types directly)

public typealias ELGlassesSDKType = XYGlassesSDK
public typealias ELGCentralManager = XYGCentralManager
public typealias ELGCentralManagerDelegate = XYGCentralManagerDelegate
public typealias ELGSDKManager = XYGSDKManager
public typealias ELGSDKManagerDelegate = XYGSDKManagerDelegate
public typealias ELGMediaDownloader = XYGMediaDownloader
public typealias ELGMediaDownloaderDelegate = XYGMediaDownloaderDelegate
