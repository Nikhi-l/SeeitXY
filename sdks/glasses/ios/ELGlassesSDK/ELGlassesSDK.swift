//
//  ELGlassesSDK.swift
//  ELGlassesSDK
//
//  Smart glasses SDK umbrella file.
//  Import this to get all ELGlassesSDK types.
//

import Foundation

/// ELGlassesSDK version
public let ELGlassesSDKVersion = "1.0.0"

/// ELGlassesSDK namespace
public enum ELGlassesSDK {
    /// SDK version string
    public static var version: String { ELGlassesSDKVersion }

    /// Initialize the SDK
    public static func initialize() {
        // Ensure managers are initialized
        _ = ELGCentralManager.shared
        _ = ELGSDKManager.shared
        _ = ELGMediaDownloader.shared
    }
}

// MARK: - Convenience Type Aliases

/// Type alias for the central manager
public typealias GlassesCentralManager = ELGCentralManager

/// Type alias for the SDK manager
public typealias GlassesSDKManager = ELGSDKManager

/// Type alias for the media downloader
public typealias GlassesMediaDownloader = ELGMediaDownloader

/// Type alias for the device
public typealias GlassesDevice = ELGDevice
