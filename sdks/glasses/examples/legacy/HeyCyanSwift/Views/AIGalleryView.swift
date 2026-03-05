//
//  AIGalleryView.swift
//  HeyCyanSwift
//
//  Modern AI Image Gallery with premium design
//

import SwiftUI
import Photos
import GlassesFramework

struct AIImage: Identifiable {
    let id: UUID
    let image: UIImage
    let timestamp: Date

    init(id: UUID = UUID(), image: UIImage, timestamp: Date) {
        self.id = id
        self.image = image
        self.timestamp = timestamp
    }
}

class AIImageStore: ObservableObject {
    static let shared = AIImageStore()
    @Published var images: [AIImage] = []

    private let documentsDirectory = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
    private let imagesFolder: URL

    private init() {
        imagesFolder = documentsDirectory.appendingPathComponent("AIImages")
        try? FileManager.default.createDirectory(at: imagesFolder, withIntermediateDirectories: true)
        loadImages()
    }

    func addImage(_ image: UIImage) {
        let aiImage = AIImage(image: image, timestamp: Date())
        images.insert(aiImage, at: 0)
        saveImageToDisk(aiImage)
    }

    func removeImage(_ aiImage: AIImage) {
        images.removeAll { $0.id == aiImage.id }
        deleteImageFromDisk(aiImage)
    }

    func clearAll() {
        for image in images {
            deleteImageFromDisk(image)
        }
        images.removeAll()
    }

    private func saveImageToDisk(_ aiImage: AIImage) {
        let filename = "\(aiImage.id.uuidString).jpg"
        let url = imagesFolder.appendingPathComponent(filename)
        if let data = aiImage.image.jpegData(compressionQuality: 0.8) {
            try? data.write(to: url)
        }
    }

    private func deleteImageFromDisk(_ aiImage: AIImage) {
        let filename = "\(aiImage.id.uuidString).jpg"
        let url = imagesFolder.appendingPathComponent(filename)
        try? FileManager.default.removeItem(at: url)
    }

    private func loadImages() {
        guard let files = try? FileManager.default.contentsOfDirectory(at: imagesFolder, includingPropertiesForKeys: [.creationDateKey]) else { return }

        for file in files {
            let filename = file.lastPathComponent
            let uuidString = filename.replacingOccurrences(of: ".jpg", with: "")

            if let uuid = UUID(uuidString: uuidString),
               let data = try? Data(contentsOf: file),
               let image = UIImage(data: data),
               let attributes = try? FileManager.default.attributesOfItem(atPath: file.path),
               let creationDate = attributes[.creationDate] as? Date {
                let aiImage = AIImage(id: uuid, image: image, timestamp: creationDate)
                images.append(aiImage)
            }
        }

        images.sort { $0.timestamp > $1.timestamp }
    }
}

struct AIGalleryView: View {
    @StateObject private var imageStore = AIImageStore.shared
    @State private var selectedImage: AIImage?
    @State private var showingShareSheet = false
    @State private var imageToShare: UIImage?
    @State private var showingDeleteConfirmation = false
    @State private var isSelectionMode = false
    @State private var selectedImages = Set<UUID>()
    @State private var showingSaveAlert = false
    @State private var saveAlertMessage = ""
    @State private var viewMode: ViewMode = .grid

    enum ViewMode {
        case grid
        case scroll
    }

    let columns = [
        GridItem(.flexible(), spacing: 8),
        GridItem(.flexible(), spacing: 8),
        GridItem(.flexible(), spacing: 8)
    ]

    var selectedCount: Int {
        selectedImages.count
    }

    var body: some View {
        ZStack {
            // Background
            AppTheme.backgroundGradient
                .ignoresSafeArea()

            if viewMode == .scroll {
                TikTokScrollView(
                    imageStore: imageStore,
                    viewMode: $viewMode,
                    imageToShare: $imageToShare,
                    showingShareSheet: $showingShareSheet
                )
            } else {
                VStack(spacing: 0) {
                    // Header
                    galleryHeader

                    // Content
                    if imageStore.images.isEmpty {
                        emptyStateView
                    } else {
                        galleryGrid
                    }
                }
            }
        }
        .alert(isSelectionMode ? "Delete Selected Images?" : "Delete All Images?", isPresented: $showingDeleteConfirmation) {
            Button("Delete", role: .destructive) {
                if isSelectionMode {
                    deleteSelectedImages()
                } else {
                    imageStore.clearAll()
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text(isSelectionMode ?
                "This will permanently delete \(selectedCount) selected image(s) from the gallery." :
                "This will permanently delete all AI images from the gallery.")
        }
        .alert("Photo Library", isPresented: $showingSaveAlert) {
            Button("OK") { }
        } message: {
            Text(saveAlertMessage)
        }
        .sheet(item: $selectedImage) { image in
            ImageDetailView(aiImage: image, onShare: { img in
                imageToShare = img
                showingShareSheet = true
            })
        }
        .sheet(isPresented: $showingShareSheet) {
            if let imageToShare = imageToShare {
                ShareSheet(image: imageToShare)
            }
        }
    }

    // MARK: - Header
    private var galleryHeader: some View {
        VStack(spacing: 16) {
            HStack {
                if isSelectionMode {
                    Button("Cancel") {
                        exitSelectionMode()
                    }
                    .font(.body)
                    .foregroundColor(AppTheme.gray700)
                }

                Spacer()

                Text(isSelectionMode ? "\(selectedCount) Selected" : "AI Gallery")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(AppTheme.gray900)

                Spacer()

                if isSelectionMode {
                    // Selection mode actions
                    HStack(spacing: 16) {
                        Button(action: selectAll) {
                            Image(systemName: "checkmark.square")
                                .font(.system(size: 20))
                                .foregroundColor(AppTheme.gray700)
                        }

                        Button(action: saveSelectedToPhotoLibrary) {
                            Image(systemName: "square.and.arrow.down")
                                .font(.system(size: 20))
                                .foregroundColor(selectedImages.isEmpty ? AppTheme.gray400 : AppTheme.gray700)
                        }
                        .disabled(selectedImages.isEmpty)

                        Button(action: { showingDeleteConfirmation = true }) {
                            Image(systemName: "trash")
                                .font(.system(size: 20))
                                .foregroundColor(selectedImages.isEmpty ? AppTheme.gray400 : AppTheme.red600)
                        }
                        .disabled(selectedImages.isEmpty)
                    }
                } else {
                    // Normal mode actions
                    HStack(spacing: 16) {
                        Button(action: { viewMode = viewMode == .grid ? .scroll : .grid }) {
                            Image(systemName: viewMode == .grid ? "rectangle.stack" : "square.grid.3x3")
                                .font(.system(size: 20))
                                .foregroundColor(imageStore.images.isEmpty ? AppTheme.gray400 : AppTheme.gray700)
                        }
                        .disabled(imageStore.images.isEmpty)

                        Button(action: { isSelectionMode = true }) {
                            Text("Select")
                                .font(.body)
                                .foregroundColor(imageStore.images.isEmpty ? AppTheme.gray400 : AppTheme.gray700)
                        }
                        .disabled(imageStore.images.isEmpty)
                    }
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 60)

            // Stats bar
            if !imageStore.images.isEmpty && !isSelectionMode {
                HStack(spacing: 16) {
                    HStack(spacing: 6) {
                        Image(systemName: "photo.stack.fill")
                            .font(.system(size: 14))
                            .foregroundColor(AppTheme.purple500)
                        Text("\(imageStore.images.count) images")
                            .font(.subheadline)
                            .foregroundColor(AppTheme.gray600)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Color.white.opacity(0.8))
                    .cornerRadius(100)

                    Spacer()
                }
                .padding(.horizontal, 24)
            }
        }
        .padding(.bottom, 16)
    }

    // MARK: - Empty State
    private var emptyStateView: some View {
        VStack(spacing: 24) {
            Spacer()

            ZStack {
                Circle()
                    .fill(AppTheme.purple50)
                    .frame(width: 120, height: 120)

                Image(systemName: "photo.on.rectangle.angled")
                    .font(.system(size: 48, weight: .light))
                    .foregroundColor(AppTheme.purple400)
            }

            VStack(spacing: 8) {
                Text("No AI Images Yet")
                    .font(.title3)
                    .fontWeight(.semibold)
                    .foregroundColor(AppTheme.gray900)

                Text("Take AI photos with your glasses\nto see them here")
                    .font(.body)
                    .foregroundColor(AppTheme.gray500)
                    .multilineTextAlignment(.center)
            }

            Spacer()
        }
    }

    // MARK: - Gallery Grid
    private var galleryGrid: some View {
        ScrollView(showsIndicators: false) {
            LazyVGrid(columns: columns, spacing: 8) {
                ForEach(imageStore.images) { aiImage in
                    ModernImageThumbnail(
                        image: aiImage.image,
                        isSelected: selectedImages.contains(aiImage.id),
                        isSelectionMode: isSelectionMode,
                        onTap: {
                            if isSelectionMode {
                                toggleSelection(for: aiImage)
                            } else {
                                selectedImage = aiImage
                            }
                        },
                        onLongPress: {
                            if !isSelectionMode {
                                withAnimation(.spring()) {
                                    isSelectionMode = true
                                    toggleSelection(for: aiImage)
                                }
                            }
                        }
                    )
                }
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 40)
        }
    }

    // MARK: - Helper Functions

    private func toggleSelection(for aiImage: AIImage) {
        if selectedImages.contains(aiImage.id) {
            selectedImages.remove(aiImage.id)
        } else {
            selectedImages.insert(aiImage.id)
        }
    }

    private func selectAll() {
        if selectedImages.count == imageStore.images.count {
            selectedImages.removeAll()
        } else {
            selectedImages = Set(imageStore.images.map { $0.id })
        }
    }

    private func exitSelectionMode() {
        isSelectionMode = false
        selectedImages.removeAll()
    }

    private func deleteSelectedImages() {
        let imagesToDelete = imageStore.images.filter { selectedImages.contains($0.id) }
        for image in imagesToDelete {
            imageStore.removeImage(image)
        }
        exitSelectionMode()
    }

    private func saveSelectedToPhotoLibrary() {
        let imagesToSave = imageStore.images.filter { selectedImages.contains($0.id) }

        PHPhotoLibrary.requestAuthorization { status in
            DispatchQueue.main.async {
                switch status {
                case .authorized, .limited:
                    var savedCount = 0
                    for aiImage in imagesToSave {
                        UIImageWriteToSavedPhotosAlbum(aiImage.image, nil, nil, nil)
                        savedCount += 1
                    }
                    self.saveAlertMessage = "\(savedCount) image(s) saved to photo library!"
                    self.showingSaveAlert = true
                    self.exitSelectionMode()
                case .denied, .restricted:
                    self.saveAlertMessage = "Photo library access denied. Please enable in Settings."
                    self.showingSaveAlert = true
                case .notDetermined:
                    self.saveAlertMessage = "Photo library access not determined."
                    self.showingSaveAlert = true
                @unknown default:
                    self.saveAlertMessage = "Unknown error occurred."
                    self.showingSaveAlert = true
                }
            }
        }
    }
}

// MARK: - Modern Image Thumbnail
struct ModernImageThumbnail: View {
    let image: UIImage
    let isSelected: Bool
    let isSelectionMode: Bool
    let onTap: () -> Void
    let onLongPress: () -> Void

    @State private var isPressed = false

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Image(uiImage: image)
                .resizable()
                .aspectRatio(contentMode: .fill)
                .frame(height: 130)
                .clipped()
                .cornerRadius(16)
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(isSelected ? AppTheme.purple500 : Color.clear, lineWidth: 3)
                )
                .scaleEffect(isPressed ? 0.95 : (isSelected && isSelectionMode ? 0.95 : 1.0))
                .shadow(color: AppTheme.gray900.opacity(0.08), radius: 8, y: 4)

            // Selection checkbox
            if isSelectionMode {
                ZStack {
                    Circle()
                        .fill(isSelected ? AppTheme.purple500 : Color.white)
                        .frame(width: 28, height: 28)
                        .shadow(color: AppTheme.gray900.opacity(0.1), radius: 4, y: 2)

                    if isSelected {
                        Image(systemName: "checkmark")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(.white)
                    }
                }
                .padding(10)
            }
        }
        .animation(.spring(response: 0.3, dampingFraction: 0.6), value: isSelected)
        .animation(.spring(response: 0.2, dampingFraction: 0.7), value: isPressed)
        .onTapGesture {
            onTap()
        }
        .onLongPressGesture(minimumDuration: 0.3) {
            onLongPress()
        } onPressingChanged: { pressing in
            isPressed = pressing
        }
    }
}

// MARK: - Image Detail View
struct ImageDetailView: View {
    let aiImage: AIImage
    let onShare: (UIImage) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var showingSaveAlert = false
    @State private var saveAlertMessage = ""

    func saveToPhotoLibrary(_ image: UIImage) {
        PHPhotoLibrary.requestAuthorization { status in
            DispatchQueue.main.async {
                switch status {
                case .authorized, .limited:
                    UIImageWriteToSavedPhotosAlbum(image, nil, nil, nil)
                    saveAlertMessage = "Image saved to photo library!"
                    showingSaveAlert = true
                case .denied, .restricted:
                    saveAlertMessage = "Photo library access denied. Please enable in Settings."
                    showingSaveAlert = true
                case .notDetermined:
                    saveAlertMessage = "Photo library access not determined."
                    showingSaveAlert = true
                @unknown default:
                    saveAlertMessage = "Unknown error occurred."
                    showingSaveAlert = true
                }
            }
        }
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VStack(spacing: 0) {
                // Header
                HStack {
                    Button(action: { dismiss() }) {
                        Image(systemName: "xmark")
                            .font(.system(size: 20, weight: .medium))
                            .foregroundColor(.white)
                            .frame(width: 44, height: 44)
                            .background(Color.white.opacity(0.2))
                            .cornerRadius(22)
                    }

                    Spacer()

                    HStack(spacing: 16) {
                        Button(action: { saveToPhotoLibrary(aiImage.image) }) {
                            Image(systemName: "square.and.arrow.down")
                                .font(.system(size: 20))
                                .foregroundColor(.white)
                                .frame(width: 44, height: 44)
                                .background(Color.white.opacity(0.2))
                                .cornerRadius(22)
                        }

                        Button(action: {
                            onShare(aiImage.image)
                            dismiss()
                        }) {
                            Image(systemName: "square.and.arrow.up")
                                .font(.system(size: 20))
                                .foregroundColor(.white)
                                .frame(width: 44, height: 44)
                                .background(Color.white.opacity(0.2))
                                .cornerRadius(22)
                        }
                    }
                }
                .padding(.horizontal, 24)
                .padding(.top, 16)

                Spacer()

                // Image
                Image(uiImage: aiImage.image)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .cornerRadius(16)
                    .padding(.horizontal, 16)

                Spacer()

                // Footer
                VStack(spacing: 8) {
                    Text("Captured")
                        .font(.caption)
                        .foregroundColor(.gray)

                    Text("\(aiImage.timestamp, style: .date) at \(aiImage.timestamp, style: .time)")
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(.white)
                }
                .padding(.bottom, 40)
            }
        }
        .alert("Photo Library", isPresented: $showingSaveAlert) {
            Button("OK") { }
        } message: {
            Text(saveAlertMessage)
        }
    }
}

struct ShareSheet: UIViewControllerRepresentable {
    let image: UIImage

    func makeUIViewController(context: Context) -> UIActivityViewController {
        let controller = UIActivityViewController(
            activityItems: [image],
            applicationActivities: nil
        )
        return controller
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

// MARK: - TikTok Style Scroll View
struct TikTokScrollView: View {
    @ObservedObject var imageStore: AIImageStore
    @Binding var viewMode: AIGalleryView.ViewMode
    @Binding var imageToShare: UIImage?
    @Binding var showingShareSheet: Bool

    @State private var currentIndex = 0
    @State private var showingSaveAlert = false
    @State private var saveAlertMessage = ""

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            if imageStore.images.isEmpty {
                emptyStateView
            } else {
                imageScrollView
            }
        }
        .alert("Photo Library", isPresented: $showingSaveAlert) {
            Button("OK") { }
        } message: {
            Text(saveAlertMessage)
        }
    }

    @ViewBuilder
    private var emptyStateView: some View {
        VStack(spacing: 24) {
            Image(systemName: "photo.on.rectangle.angled")
                .font(.system(size: 60))
                .foregroundColor(.gray)

            Text("No AI Images Yet")
                .font(.headline)
                .foregroundColor(.white)

            Text("Take AI photos with your glasses to see them here")
                .font(.caption)
                .foregroundColor(.gray)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
        }
    }

    @ViewBuilder
    private var imageScrollView: some View {
        TabView(selection: $currentIndex) {
            ForEach(Array(imageStore.images.enumerated()), id: \.element.id) { index, aiImage in
                imageCell(index: index, aiImage: aiImage)
                    .tag(index)
            }
        }
        .tabViewStyle(PageTabViewStyle(indexDisplayMode: .never))
        .ignoresSafeArea()
    }

    @ViewBuilder
    private func imageCell(index: Int, aiImage: AIImage) -> some View {
        ZStack {
            Image(uiImage: aiImage.image)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color.black)

            VStack {
                topBar(index: index, aiImage: aiImage)
                    .padding()

                Spacer()

                bottomActions(aiImage: aiImage)
                    .padding()
                    .background(
                        LinearGradient(
                            gradient: Gradient(colors: [Color.black.opacity(0.8), Color.clear]),
                            startPoint: .bottom,
                            endPoint: .top
                        )
                        .frame(height: 150)
                    )
            }
        }
    }

    @ViewBuilder
    private func topBar(index: Int, aiImage: AIImage) -> some View {
        HStack {
            Button(action: { viewMode = .grid }) {
                Image(systemName: "xmark")
                    .font(.title2)
                    .foregroundColor(.white)
                    .padding()
                    .background(Circle().fill(Color.black.opacity(0.5)))
            }

            Spacer()

            Text("\(index + 1) / \(imageStore.images.count)")
                .font(.headline)
                .foregroundColor(.white)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Capsule().fill(Color.black.opacity(0.5)))

            Spacer()

            Button(action: {
                imageToShare = aiImage.image
                showingShareSheet = true
            }) {
                Image(systemName: "square.and.arrow.up")
                    .font(.title2)
                    .foregroundColor(.white)
                    .padding()
                    .background(Circle().fill(Color.black.opacity(0.5)))
            }
        }
    }

    @ViewBuilder
    private func bottomActions(aiImage: AIImage) -> some View {
        HStack(spacing: 30) {
            Button(action: { saveToPhotoLibrary(aiImage.image) }) {
                VStack(spacing: 4) {
                    Image(systemName: "square.and.arrow.down")
                        .font(.title)
                    Text("Save")
                        .font(.caption)
                }
                .foregroundColor(.white)
            }

            Button(action: { deleteImage(aiImage) }) {
                VStack(spacing: 4) {
                    Image(systemName: "trash")
                        .font(.title)
                    Text("Delete")
                        .font(.caption)
                }
                .foregroundColor(.white)
            }

            VStack(spacing: 4) {
                Image(systemName: "info.circle")
                    .font(.title)
                Text(aiImage.timestamp, style: .date)
                    .font(.caption)
            }
            .foregroundColor(.white)
        }
    }

    private func saveToPhotoLibrary(_ image: UIImage) {
        PHPhotoLibrary.requestAuthorization { status in
            DispatchQueue.main.async {
                switch status {
                case .authorized, .limited:
                    UIImageWriteToSavedPhotosAlbum(image, nil, nil, nil)
                    saveAlertMessage = "Image saved to photo library!"
                    showingSaveAlert = true
                case .denied, .restricted:
                    saveAlertMessage = "Photo library access denied. Please enable in Settings."
                    showingSaveAlert = true
                case .notDetermined:
                    saveAlertMessage = "Photo library access not determined."
                    showingSaveAlert = true
                @unknown default:
                    saveAlertMessage = "Unknown error occurred."
                    showingSaveAlert = true
                }
            }
        }
    }

    private func deleteImage(_ aiImage: AIImage) {
        imageStore.removeImage(aiImage)
        if currentIndex >= imageStore.images.count && currentIndex > 0 {
            currentIndex = imageStore.images.count - 1
        }
    }
}

#Preview {
    AIGalleryView()
}
