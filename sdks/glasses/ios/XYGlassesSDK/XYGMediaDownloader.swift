//
//  XYGMediaDownloader.swift
//  XYGlassesSDK
//
//  Media download manager for transferring files from XY K900 glasses via WiFi socket.
//  Uses XYSocketManager (TCP socket on port 6000/6001) instead of HTTP.
//

import Foundation
import UIKit

// MARK: - Delegate Protocol

/// Delegate protocol for media download events
@objc public protocol XYGMediaDownloaderDelegate: AnyObject {

    /// Called when download progress updates
    @objc optional func downloader(_ downloader: XYGMediaDownloader, didUpdateProgress progress: Float, for fileName: String)

    /// Called when a file download completes
    @objc optional func downloader(_ downloader: XYGMediaDownloader, didFinishDownloading fileURL: URL, for fileName: String)

    /// Called when a download fails
    @objc optional func downloader(_ downloader: XYGMediaDownloader, didFailWithError error: Error, for fileName: String)

    /// Called when all downloads complete
    @objc optional func downloaderDidFinishAllDownloads(_ downloader: XYGMediaDownloader)

    /// Called when socket connection state changes
    @objc optional func downloader(_ downloader: XYGMediaDownloader, didChangeConnectionState connected: Bool)
}

// MARK: - Media Item

/// Represents a media file on the glasses
@objc public class XYGMediaItem: NSObject {
    @objc public let name: String
    @objc public let type: XYGMediaType
    @objc public let size: Int64
    @objc public let createdAt: Date?

    @objc public init(name: String, type: XYGMediaType, size: Int64, createdAt: Date? = nil) {
        self.name = name
        self.type = type
        self.size = size
        self.createdAt = createdAt
        super.init()
    }
}

/// Media type enumeration
@objc public enum XYGMediaType: Int {
    case photo
    case video
    case audio
    case unknown
}

// Backward-compatible aliases
public typealias ELGMediaType = XYGMediaType
public typealias ELGMediaItem = XYGMediaItem

// MARK: - Media Downloader

/// Manages downloading media files from XY K900 glasses via WiFi socket (XYSocketManager).
/// Unlike the HTTP-based QCSDK downloader, XY uses TCP socket connections.
@objc public class XYGMediaDownloader: NSObject {

    // MARK: - Singleton

    /// Shared instance
    @objc public static let shared = XYGMediaDownloader()

    // MARK: - Properties

    /// Delegate for receiving events
    @objc public weak var delegate: XYGMediaDownloaderDelegate?

    /// Whether downloads are in progress
    @objc public private(set) var isDownloading: Bool = false

    /// Whether the socket is connected
    @objc public private(set) var isSocketConnected: Bool = false

    // MARK: - Private Properties

    private let socketManager: XYSocketManager
    private var currentFileName: String?
    private var currentFileSize: Int = 0
    private var currentFileData: Data = Data()

    // MARK: - Initialization

    private override init() {
        self.socketManager = XYSocketManager.sharedInstance()
        super.init()
        setupCallbacks()
    }

    private func setupCallbacks() {
        // Socket connection status
        socketManager.connectStatusBlock = { [weak self] error in
            guard let self else { return }
            let connected = (error == nil)
            self.isSocketConnected = connected
            DispatchQueue.main.async {
                self.delegate?.downloader?(self, didChangeConnectionState: connected)
            }
            if let error = error {
                NSLog("XYGMediaDownloader: Socket connection error: %@", error.localizedDescription)
            } else {
                NSLog("XYGMediaDownloader: Socket connected")
            }
        }

        // File data receive callback
        socketManager.receiveDataBlock = { [weak self] isCompleted, fileDataType, fileName, data, fileSize in
            guard let self, let fileName = fileName, let data = data else { return }

            DispatchQueue.main.async {
                if self.currentFileName != fileName {
                    // New file starting
                    self.currentFileName = fileName
                    self.currentFileSize = fileSize
                    self.currentFileData = Data()
                    self.isDownloading = true
                }

                // Accumulate data
                self.currentFileData.append(data)

                // Report progress
                if self.currentFileSize > 0 {
                    let progress = Float(self.currentFileData.count) / Float(self.currentFileSize)
                    self.delegate?.downloader?(self, didUpdateProgress: progress, for: fileName)
                }

                if isCompleted {
                    // Save file to disk
                    let mediaType = self.xyFileDataTypeToMediaType(fileDataType)
                    let destURL = self.destinationURL(for: fileName, type: mediaType)

                    do {
                        try self.currentFileData.write(to: destURL)
                        self.delegate?.downloader?(self, didFinishDownloading: destURL, for: fileName)
                    } catch {
                        self.delegate?.downloader?(self, didFailWithError: error, for: fileName)
                    }

                    // Reset state
                    self.currentFileName = nil
                    self.currentFileData = Data()
                    self.currentFileSize = 0
                    self.isDownloading = false
                }
            }
        }
    }

    // MARK: - Public Methods

    /// Connect to the glasses WiFi socket for file transfer.
    /// Call this after the glasses WiFi hotspot is enabled and the phone has joined it.
    @objc public func connectSocket() {
        socketManager.xy_connectSocket()
    }

    /// Request file transfer from glasses.
    /// The glasses will start sending files via the socket connection.
    /// - Parameter type: Type of media to transfer (photo, video, audio, or all)
    @objc public func requestTransfer(type: XYFileType) {
        guard isSocketConnected else {
            NSLog("XYGMediaDownloader: Cannot request transfer — socket not connected")
            return
        }
        XYGSDKManager.shared.requestFileTransfer(type: type)
    }

    /// Cancel current download
    @objc public func cancelDownload() {
        currentFileName = nil
        currentFileData = Data()
        currentFileSize = 0
        isDownloading = false
    }

    // MARK: - Utility

    /// Convert XYDataUtil stream data to file model
    @objc public func convertStreamToFile(data: Data) -> XYFileRespondModel? {
        return XYDataUtil.xy_convertStreamToFileData(with: data)
    }

    // MARK: - Private Helpers

    private func xyFileDataTypeToMediaType(_ type: XYFileDataType) -> XYGMediaType {
        switch type {
        case .photo: return .photo
        case .video: return .video
        case .audio: return .audio
        @unknown default: return .unknown
        }
    }

    private func destinationURL(for fileName: String, type: XYGMediaType) -> URL {
        let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        let subfolder: String
        switch type {
        case .photo: subfolder = "GlassesMedia/Photos"
        case .video: subfolder = "GlassesMedia/Videos"
        case .audio: subfolder = "GlassesMedia/Audio"
        case .unknown: subfolder = "GlassesMedia"
        }
        let mediaFolder = documentsPath.appendingPathComponent(subfolder)
        try? FileManager.default.createDirectory(at: mediaFolder, withIntermediateDirectories: true)
        return mediaFolder.appendingPathComponent(fileName)
    }
}
