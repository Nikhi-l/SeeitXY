//
//  ELGMediaDownloader.swift
//  ELGlassesSDK
//
//  Media download manager for transferring files from smart glasses via WiFi.
//

import Foundation
import UIKit

// MARK: - Delegate Protocol

/// Delegate protocol for media download events
@objc public protocol ELGMediaDownloaderDelegate: AnyObject {

    /// Called when download progress updates
    @objc optional func downloader(_ downloader: ELGMediaDownloader, didUpdateProgress progress: Float, for fileName: String)

    /// Called when a file download completes
    @objc optional func downloader(_ downloader: ELGMediaDownloader, didFinishDownloading fileURL: URL, for fileName: String)

    /// Called when a download fails
    @objc optional func downloader(_ downloader: ELGMediaDownloader, didFailWithError error: Error, for fileName: String)

    /// Called when all downloads complete
    @objc optional func downloaderDidFinishAllDownloads(_ downloader: ELGMediaDownloader)
}

// MARK: - Media Item

/// Represents a media file on the glasses
@objc public class ELGMediaItem: NSObject {
    @objc public let name: String
    @objc public let type: ELGMediaType
    @objc public let size: Int64
    @objc public let createdAt: Date?

    @objc public init(name: String, type: ELGMediaType, size: Int64, createdAt: Date? = nil) {
        self.name = name
        self.type = type
        self.size = size
        self.createdAt = createdAt
        super.init()
    }
}

/// Media type enumeration
@objc public enum ELGMediaType: Int {
    case photo
    case video
    case audio
    case unknown
}

// MARK: - Media Downloader

/// Manages downloading media files from smart glasses via WiFi
@objc public class ELGMediaDownloader: NSObject {

    // MARK: - Singleton

    /// Shared instance
    @objc public static let shared = ELGMediaDownloader()

    // MARK: - Properties

    /// Delegate for receiving events
    @objc public weak var delegate: ELGMediaDownloaderDelegate?

    /// Base URL for HTTP downloads (set when WiFi is connected)
    @objc public var baseURL: URL?

    /// Whether downloads are in progress
    @objc public private(set) var isDownloading: Bool = false

    /// Download queue
    private var downloadQueue: [ELGMediaItem] = []

    /// URL session for downloads
    private lazy var session: URLSession = {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 60
        config.timeoutIntervalForResource = 300
        return URLSession(configuration: config, delegate: self, delegateQueue: .main)
    }()

    /// Current download task
    private var currentTask: URLSessionDownloadTask?

    /// Current item being downloaded
    private var currentItem: ELGMediaItem?

    // MARK: - Initialization

    private override init() {
        super.init()
    }

    // MARK: - Public Methods

    /// Configure the downloader with device IP
    /// - Parameter ipAddress: The WiFi IP address of the glasses
    @objc public func configure(ipAddress: String) {
        baseURL = URL(string: "http://\(ipAddress)")
    }

    /// Fetch the list of media files on the device
    /// - Parameter completion: Completion handler with the list of media items
    @objc public func fetchMediaList(completion: @escaping ([ELGMediaItem]?, Error?) -> Void) {
        guard let baseURL = baseURL else {
            completion(nil, NSError(domain: "ELGlassesSDK", code: -1, userInfo: [NSLocalizedDescriptionKey: "Base URL not configured"]))
            return
        }

        let listURL = baseURL.appendingPathComponent("DCIM/list")

        let task = session.dataTask(with: listURL) { data, response, error in
            if let error = error {
                completion(nil, error)
                return
            }

            guard let data = data else {
                completion(nil, NSError(domain: "ELGlassesSDK", code: -2, userInfo: [NSLocalizedDescriptionKey: "No data received"]))
                return
            }

            // Parse the file list (format depends on device firmware)
            do {
                if let json = try JSONSerialization.jsonObject(with: data) as? [[String: Any]] {
                    let items = json.compactMap { dict -> ELGMediaItem? in
                        guard let name = dict["name"] as? String else { return nil }
                        let size = dict["size"] as? Int64 ?? 0
                        let type = self.mediaType(from: name)
                        return ELGMediaItem(name: name, type: type, size: size)
                    }
                    completion(items, nil)
                } else {
                    // Try parsing as simple text list
                    let listString = String(data: data, encoding: .utf8) ?? ""
                    let items = listString.components(separatedBy: "\n").compactMap { line -> ELGMediaItem? in
                        let name = line.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !name.isEmpty else { return nil }
                        let type = self.mediaType(from: name)
                        return ELGMediaItem(name: name, type: type, size: 0)
                    }
                    completion(items, nil)
                }
            } catch {
                completion(nil, error)
            }
        }
        task.resume()
    }

    /// Download a single media file
    /// - Parameters:
    ///   - item: The media item to download
    ///   - destinationDirectory: Directory to save the file (default: Documents)
    @objc public func download(_ item: ELGMediaItem, to destinationDirectory: URL? = nil) {
        downloadQueue.append(item)

        if !isDownloading {
            processNextDownload()
        }
    }

    /// Download multiple media files
    /// - Parameters:
    ///   - items: Array of media items to download
    ///   - destinationDirectory: Directory to save files
    @objc public func downloadAll(_ items: [ELGMediaItem], to destinationDirectory: URL? = nil) {
        downloadQueue.append(contentsOf: items)

        if !isDownloading {
            processNextDownload()
        }
    }

    /// Cancel all pending downloads
    @objc public func cancelAllDownloads() {
        currentTask?.cancel()
        currentTask = nil
        currentItem = nil
        downloadQueue.removeAll()
        isDownloading = false
    }

    // MARK: - Private Methods

    private func processNextDownload() {
        guard !downloadQueue.isEmpty else {
            isDownloading = false
            delegate?.downloaderDidFinishAllDownloads?(self)
            return
        }

        isDownloading = true
        let item = downloadQueue.removeFirst()
        currentItem = item

        guard let baseURL = baseURL else {
            delegate?.downloader?(self, didFailWithError: NSError(domain: "ELGlassesSDK", code: -1, userInfo: [NSLocalizedDescriptionKey: "Base URL not configured"]), for: item.name)
            processNextDownload()
            return
        }

        let fileURL = baseURL.appendingPathComponent("DCIM/\(item.name)")
        let task = session.downloadTask(with: fileURL)
        currentTask = task
        task.resume()
    }

    private func mediaType(from fileName: String) -> ELGMediaType {
        let ext = (fileName as NSString).pathExtension.lowercased()
        switch ext {
        case "jpg", "jpeg", "png", "heic":
            return .photo
        case "mp4", "mov", "avi":
            return .video
        case "mp3", "wav", "m4a", "aac":
            return .audio
        default:
            return .unknown
        }
    }

    private func destinationURL(for fileName: String) -> URL {
        let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        let mediaFolder = documentsPath.appendingPathComponent("GlassesMedia")

        // Create folder if needed
        try? FileManager.default.createDirectory(at: mediaFolder, withIntermediateDirectories: true)

        return mediaFolder.appendingPathComponent(fileName)
    }
}

// MARK: - URLSession Delegate

extension ELGMediaDownloader: URLSessionDownloadDelegate {

    public func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didFinishDownloadingTo location: URL) {
        guard let item = currentItem else { return }

        let destinationURL = self.destinationURL(for: item.name)

        do {
            // Remove existing file if present
            try? FileManager.default.removeItem(at: destinationURL)

            // Move downloaded file to destination
            try FileManager.default.moveItem(at: location, to: destinationURL)

            delegate?.downloader?(self, didFinishDownloading: destinationURL, for: item.name)
        } catch {
            delegate?.downloader?(self, didFailWithError: error, for: item.name)
        }

        currentItem = nil
        currentTask = nil
        processNextDownload()
    }

    public func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didWriteData bytesWritten: Int64, totalBytesWritten: Int64, totalBytesExpectedToWrite: Int64) {
        guard let item = currentItem else { return }

        let progress = totalBytesExpectedToWrite > 0 ? Float(totalBytesWritten) / Float(totalBytesExpectedToWrite) : 0
        delegate?.downloader?(self, didUpdateProgress: progress, for: item.name)
    }

    public func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        guard let error = error, let item = currentItem else { return }

        delegate?.downloader?(self, didFailWithError: error, for: item.name)

        currentItem = nil
        currentTask = nil
        processNextDownload()
    }
}
