//
//  ContentView.swift
//  HeyCyanSwift
//
//  Modern premium UI for HeyCyan Smart Glasses
//

import SwiftUI
import GlassesFramework

// MARK: - Screen Navigation
enum AppScreen {
    case home
    case scan
    case dashboard
    case gallery
    case settings
}

struct ContentView: View {
    @StateObject private var viewModel = ContentViewModel()
    @State private var currentScreen: AppScreen = .home

    var body: some View {
        ZStack {
            // Premium gradient background
            AppTheme.backgroundGradient
                .ignoresSafeArea()

            // Screen content
            Group {
                switch currentScreen {
                case .home:
                    HomeScreen(
                        isConnected: viewModel.isConnected,
                        device: viewModel.isConnected ? createDeviceInfo() : nil,
                        onConnect: { currentScreen = .scan },
                        onOpenDashboard: { currentScreen = .dashboard }
                    )

                case .scan:
                    ScanScreen(
                        onConnect: { device in
                            viewModel.bluetoothManager.connect(to: device)
                            currentScreen = .dashboard
                        },
                        onBack: { currentScreen = .home }
                    )

                case .dashboard:
                    DashboardScreen(
                        viewModel: viewModel,
                        onNavigate: { screen in currentScreen = screen },
                        onDisconnect: {
                            viewModel.bluetoothManager.disconnect()
                            currentScreen = .home
                        }
                    )

                case .gallery:
                    GalleryScreen(onBack: { currentScreen = .dashboard })

                case .settings:
                    SettingsScreen(
                        viewModel: viewModel,
                        onBack: { currentScreen = .dashboard },
                        onDisconnect: {
                            viewModel.bluetoothManager.disconnect()
                            currentScreen = .home
                        }
                    )
                }
            }
            .transition(.opacity.combined(with: .scale(scale: 0.98)))
        }
        .animation(.easeInOut(duration: 0.3), value: currentScreen)
        .onChange(of: viewModel.isConnected) { newValue in
            if newValue && currentScreen == .scan {
                currentScreen = .dashboard
            } else if !newValue && currentScreen != .home && currentScreen != .scan {
                currentScreen = .home
            }
        }
    }

    private func createDeviceInfo() -> DeviceDisplayInfo {
        DeviceDisplayInfo(
            id: UUID().uuidString,
            name: viewModel.connectedDeviceName,
            battery: viewModel.bluetoothManager.deviceInfo.batteryLevel,
            storage: 2048
        )
    }
}

// MARK: - Device Display Info
struct DeviceDisplayInfo {
    let id: String
    let name: String
    let battery: Int
    let storage: Int
}

// MARK: - Home Screen
struct HomeScreen: View {
    let isConnected: Bool
    let device: DeviceDisplayInfo?
    let onConnect: () -> Void
    let onOpenDashboard: () -> Void

    @State private var glassesScale: CGFloat = 1.0
    @State private var glassesRotation: Double = 0
    @State private var showPulse = false

    var body: some View {
        VStack(spacing: 0) {
            Spacer()

            // Status badge
            StatusBadge(
                text: isConnected ? "Connected Device" : "Smart Glasses Platform",
                isLive: isConnected
            )
            .padding(.bottom, 32)

            // Title
            Text(isConnected ? "Your K900" : "Vision, simplified.")
                .font(.system(size: 42, weight: .bold))
                .foregroundColor(AppTheme.gray900)
                .multilineTextAlignment(.center)
                .padding(.bottom, 16)

            // Subtitle
            Text(isConnected
                ? "Manage your smart glasses and sync media seamlessly."
                : "Connect your K900 to sync media and manage settings.")
                .font(.body)
                .foregroundColor(AppTheme.gray600)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
                .padding(.bottom, 48)

            // Glasses visual
            ZStack {
                // Pulse rings
                if !isConnected {
                    ForEach(0..<3, id: \.self) { index in
                        Circle()
                            .stroke(AppTheme.purple400.opacity(0.2), lineWidth: 2)
                            .frame(width: 200 + CGFloat(index * 40), height: 200 + CGFloat(index * 40))
                            .scaleEffect(showPulse ? 1.2 : 1.0)
                            .opacity(showPulse ? 0 : 0.6)
                            .animation(
                                .easeOut(duration: 2.0)
                                .repeatForever(autoreverses: false)
                                .delay(Double(index) * 0.3),
                                value: showPulse
                            )
                    }
                }

                // Glasses icon container
                ZStack {
                    // Glow effect
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [
                                    AppTheme.purple400.opacity(0.3),
                                    AppTheme.blue400.opacity(0.1),
                                    Color.clear
                                ],
                                center: .center,
                                startRadius: 40,
                                endRadius: 120
                            )
                        )
                        .frame(width: 240, height: 240)

                    // Inner circle
                    Circle()
                        .fill(Color.white)
                        .frame(width: 160, height: 160)
                        .shadow(color: AppTheme.gray900.opacity(0.1), radius: 30, y: 10)

                    // Glasses icon
                    Image(systemName: "eyeglasses")
                        .font(.system(size: 70, weight: .light))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [AppTheme.purple500, AppTheme.blue500],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .scaleEffect(glassesScale)
                        .rotation3DEffect(.degrees(glassesRotation), axis: (x: 0, y: 1, z: 0))
                }
            }
            .frame(height: 280)
            .padding(.bottom, 32)

            // Status pills (when connected)
            if isConnected, let device = device {
                HStack(spacing: 12) {
                    HStack(spacing: 8) {
                        Image(systemName: "battery.75")
                            .foregroundColor(AppTheme.gray700)
                        Text("\(device.battery)%")
                            .font(.subheadline)
                            .fontWeight(.medium)
                            .foregroundColor(AppTheme.gray900)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(Color.white)
                    .cornerRadius(100)
                    .shadow(color: AppTheme.gray900.opacity(0.04), radius: 4, y: 2)

                    HStack(spacing: 8) {
                        Text("2GB Free")
                            .font(.subheadline)
                            .fontWeight(.medium)
                            .foregroundColor(AppTheme.gray900)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(Color.white)
                    .cornerRadius(100)
                    .shadow(color: AppTheme.gray900.opacity(0.04), radius: 4, y: 2)
                }
                .padding(.bottom, 32)
            }

            Spacer()

            // CTA Buttons
            VStack(spacing: 12) {
                if !isConnected {
                    Button(action: onConnect) {
                        HStack(spacing: 8) {
                            Text("Get Started")
                                .fontWeight(.semibold)
                            Image(systemName: "chevron.right")
                                .font(.system(size: 14, weight: .semibold))
                        }
                    }
                    .buttonStyle(AppTheme.PrimaryButtonStyle())

                    Button(action: {}) {
                        HStack(spacing: 8) {
                            Image(systemName: "play.circle")
                                .font(.system(size: 18))
                            Text("View demo")
                                .fontWeight(.medium)
                        }
                    }
                    .buttonStyle(AppTheme.SecondaryButtonStyle())
                } else {
                    Button(action: onOpenDashboard) {
                        HStack(spacing: 8) {
                            Image(systemName: "bolt.fill")
                                .font(.system(size: 16))
                            Text("Open Dashboard")
                                .fontWeight(.semibold)
                        }
                    }
                    .buttonStyle(AppTheme.PrimaryButtonStyle())
                }
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 48)
        }
        .onAppear {
            showPulse = true
            withAnimation(.easeInOut(duration: 3).repeatForever(autoreverses: true)) {
                glassesScale = 1.05
            }
        }
    }
}

// MARK: - Dashboard Screen
struct DashboardScreen: View {
    @ObservedObject var viewModel: ContentViewModel
    let onNavigate: (AppScreen) -> Void
    let onDisconnect: () -> Void

    @State private var pendingItems = 5
    @State private var isRecordingVideo = false
    @State private var isCapturingAI = false
    @State private var showCameraFlash = false

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 24) {
                // Header
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 8) {
                            Circle()
                                .fill(AppTheme.emerald500)
                                .frame(width: 8, height: 8)
                            Text("Live")
                                .font(.subheadline)
                                .foregroundColor(AppTheme.gray600)
                        }
                        Text("Dashboard")
                            .font(.title2)
                            .fontWeight(.bold)
                            .foregroundColor(AppTheme.gray900)
                    }

                    Spacer()

                    Button(action: { onNavigate(.settings) }) {
                        Image(systemName: "gearshape.fill")
                            .font(.system(size: 20))
                            .foregroundColor(AppTheme.gray700)
                            .frame(width: 48, height: 48)
                            .background(Color.white)
                            .cornerRadius(16)
                            .shadow(color: AppTheme.gray900.opacity(0.04), radius: 4, y: 2)
                    }
                }
                .padding(.horizontal, 24)
                .padding(.top, 16)

                // Stats Grid
                LazyVGrid(columns: [
                    GridItem(.flexible(), spacing: 12),
                    GridItem(.flexible(), spacing: 12)
                ], spacing: 12) {
                    StatCard(
                        icon: "battery.75",
                        iconColor: AppTheme.gray700,
                        title: "Battery",
                        value: "\(viewModel.bluetoothManager.deviceInfo.batteryLevel)%",
                        trend: viewModel.bluetoothManager.deviceInfo.isCharging ? "Charging" : nil,
                        trendPositive: true
                    )

                    StatCard(
                        icon: "internaldrive",
                        iconColor: AppTheme.gray700,
                        title: "Storage Free",
                        value: "2GB"
                    )

                    StatCard(
                        icon: "photo.stack",
                        iconColor: AppTheme.gray700,
                        title: "Media Items",
                        value: "\(viewModel.bluetoothManager.deviceInfo.photoCount + viewModel.bluetoothManager.deviceInfo.videoCount)",
                        trend: "+\(viewModel.bluetoothManager.deviceInfo.photoCount)"
                    )

                    StatCard(
                        icon: "arrow.triangle.2.circlepath",
                        iconColor: AppTheme.gray700,
                        title: "Sync Rate",
                        value: "98.4%",
                        trend: "+18%",
                        trendPositive: true
                    )
                }
                .padding(.horizontal, 24)

                // Quick Actions
                VStack(alignment: .leading, spacing: 12) {
                    SectionHeader(title: "Quick Actions")
                        .padding(.horizontal, 24)

                    LazyVGrid(columns: [
                        GridItem(.flexible(), spacing: 12),
                        GridItem(.flexible(), spacing: 12)
                    ], spacing: 12) {
                        // Video Recording
                        QuickActionCard(
                            icon: isRecordingVideo ? "stop.fill" : "video.fill",
                            title: isRecordingVideo ? "Stop Recording" : "Record Video",
                            subtitle: isRecordingVideo ? "Recording..." : "Capture moment",
                            backgroundColor: AppTheme.red50,
                            iconColor: AppTheme.red600,
                            action: {
                                viewModel.bluetoothManager.toggleVideoRecording()
                                isRecordingVideo.toggle()
                            }
                        )

                        // Take Photo
                        QuickActionCard(
                            icon: "camera.fill",
                            title: "Take Photo",
                            subtitle: "Snap picture",
                            backgroundColor: AppTheme.blue50,
                            iconColor: AppTheme.blue600,
                            action: {
                                showCameraFlash = true
                                viewModel.bluetoothManager.takePhoto()
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                                    showCameraFlash = false
                                }
                            }
                        )
                    }
                    .padding(.horizontal, 24)

                    // AI Capture
                    Button(action: {
                        isCapturingAI = true
                        viewModel.bluetoothManager.takeAIImage()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                            isCapturingAI = false
                        }
                    }) {
                        HStack(spacing: 16) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 16)
                                    .fill(AppTheme.purple50)
                                    .frame(width: 48, height: 48)

                                if isCapturingAI {
                                    ProgressView()
                                        .progressViewStyle(CircularProgressViewStyle(tint: AppTheme.purple600))
                                } else {
                                    Image(systemName: "sparkles")
                                        .font(.system(size: 22))
                                        .foregroundColor(AppTheme.purple600)
                                }
                            }

                            VStack(alignment: .leading, spacing: 4) {
                                Text(isCapturingAI ? "Processing..." : "AI Image Capture")
                                    .font(.subheadline)
                                    .fontWeight(.medium)
                                    .foregroundColor(AppTheme.gray900)

                                Text("Capture and analyze with AI")
                                    .font(.caption)
                                    .foregroundColor(AppTheme.gray500)
                            }

                            Spacer()
                        }
                        .cardStyle()
                    }
                    .buttonStyle(PlainButtonStyle())
                    .padding(.horizontal, 24)

                    // Audio Recording
                    Button(action: {
                        viewModel.bluetoothManager.toggleAudioRecording()
                    }) {
                        HStack(spacing: 16) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 16)
                                    .fill(AppTheme.emerald500.opacity(0.1))
                                    .frame(width: 48, height: 48)

                                Image(systemName: "mic.fill")
                                    .font(.system(size: 22))
                                    .foregroundColor(AppTheme.emerald600)
                            }

                            VStack(alignment: .leading, spacing: 4) {
                                Text("Audio Recording")
                                    .font(.subheadline)
                                    .fontWeight(.medium)
                                    .foregroundColor(AppTheme.gray900)

                                Text("Capture voice memo")
                                    .font(.caption)
                                    .foregroundColor(AppTheme.gray500)
                            }

                            Spacer()
                        }
                        .cardStyle()
                    }
                    .buttonStyle(PlainButtonStyle())
                    .padding(.horizontal, 24)
                }

                // Management
                VStack(alignment: .leading, spacing: 12) {
                    SectionHeader(title: "Management")
                        .padding(.horizontal, 24)

                    ManagementRow(
                        icon: "arrow.triangle.2.circlepath",
                        title: "Synchronize",
                        subtitle: pendingItems > 0 ? "\(pendingItems) items waiting" : "Up to date",
                        badge: pendingItems > 0 ? "\(pendingItems) New" : nil,
                        action: {}
                    )
                    .padding(.horizontal, 24)

                    ManagementRow(
                        icon: "photo.stack.fill",
                        title: "Media Gallery",
                        subtitle: "View photos & videos",
                        action: { onNavigate(.gallery) }
                    )
                    .padding(.horizontal, 24)
                }

                Spacer(minLength: 40)
            }
        }
        .overlay {
            // Camera flash overlay
            if showCameraFlash {
                Color.white
                    .ignoresSafeArea()
                    .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.15), value: showCameraFlash)
        .onAppear {
            refreshData()
        }
    }

    private func refreshData() {
        viewModel.bluetoothManager.getBatteryStatus()
        viewModel.bluetoothManager.getMediaInfo()
        viewModel.bluetoothManager.getVersionInfo()
    }
}

// MARK: - Scan Screen
struct ScanScreen: View {
    @ObservedObject var bluetoothManager = GlassesSDK.bluetoothManager
    let onConnect: (DiscoveredDevice) -> Void
    let onBack: () -> Void

    @State private var isAnimating = false

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Button(action: onBack) {
                    HStack(spacing: 8) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 16, weight: .semibold))
                        Text("Back")
                            .fontWeight(.medium)
                    }
                    .foregroundColor(AppTheme.gray700)
                }

                Spacer()

                if bluetoothManager.isScanning {
                    Button(action: { bluetoothManager.stopScanning() }) {
                        HStack(spacing: 4) {
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle(tint: AppTheme.gray600))
                                .scaleEffect(0.8)
                            Text("Stop")
                                .font(.subheadline)
                                .foregroundColor(AppTheme.gray600)
                        }
                    }
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 16)
            .padding(.bottom, 24)

            // Title
            Text("Device Discovery")
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(AppTheme.gray900)
                .padding(.bottom, 8)

            Text(bluetoothManager.isScanning
                ? "Searching for nearby devices..."
                : "Found \(bluetoothManager.discoveredDevices.count) device(s)")
                .font(.body)
                .foregroundColor(AppTheme.gray600)
                .padding(.bottom, 32)

            // Radar Scanner
            RadarScannerView(
                isScanning: bluetoothManager.isScanning,
                deviceCount: bluetoothManager.discoveredDevices.count
            )
            .frame(height: 240)
            .padding(.bottom, 32)

            // Device List
            ScrollView(showsIndicators: false) {
                VStack(spacing: 12) {
                    ForEach(bluetoothManager.discoveredDevices) { device in
                        DeviceCardView(device: device) {
                            bluetoothManager.stopScanning()
                            onConnect(device)
                        }
                    }
                }
                .padding(.horizontal, 24)
            }

            Spacer()

            // Scan Again Button
            if !bluetoothManager.isScanning {
                Button(action: { bluetoothManager.startScanning() }) {
                    HStack(spacing: 8) {
                        Image(systemName: "antenna.radiowaves.left.and.right")
                        Text("Scan Again")
                            .fontWeight(.semibold)
                    }
                }
                .buttonStyle(AppTheme.PrimaryButtonStyle())
                .padding(.horizontal, 24)
                .padding(.bottom, 32)
            }
        }
        .onAppear {
            bluetoothManager.startScanning()
        }
        .onDisappear {
            bluetoothManager.stopScanning()
        }
    }
}

// MARK: - Radar Scanner
struct RadarScannerView: View {
    let isScanning: Bool
    let deviceCount: Int

    @State private var rotation: Double = 0
    @State private var pulseScale: [CGFloat] = [1, 1, 1]

    var body: some View {
        ZStack {
            // Radar rings
            ForEach(0..<3, id: \.self) { index in
                Circle()
                    .stroke(AppTheme.gray200, lineWidth: 1)
                    .frame(width: CGFloat(80 + index * 60), height: CGFloat(80 + index * 60))
            }

            // Pulse effect when scanning
            if isScanning {
                ForEach(0..<3, id: \.self) { index in
                    Circle()
                        .stroke(AppTheme.purple400.opacity(0.4), lineWidth: 2)
                        .frame(width: 80, height: 80)
                        .scaleEffect(pulseScale[index])
                        .opacity(Double(3 - Int(pulseScale[index])) / 3.0)
                }

                // Rotating sweep
                Circle()
                    .trim(from: 0, to: 0.25)
                    .stroke(
                        AngularGradient(
                            colors: [AppTheme.purple400.opacity(0), AppTheme.purple400],
                            center: .center
                        ),
                        lineWidth: 100
                    )
                    .frame(width: 200, height: 200)
                    .rotationEffect(.degrees(rotation))
            }

            // Center icon
            ZStack {
                Circle()
                    .fill(Color.white)
                    .frame(width: 64, height: 64)
                    .shadow(color: AppTheme.gray900.opacity(0.1), radius: 8, y: 4)

                Image(systemName: "eyeglasses")
                    .font(.system(size: 28))
                    .foregroundColor(isScanning ? AppTheme.purple500 : AppTheme.gray500)
            }

            // Device indicators
            if deviceCount > 0 {
                ForEach(0..<min(deviceCount, 3), id: \.self) { index in
                    Circle()
                        .fill(AppTheme.emerald500)
                        .frame(width: 12, height: 12)
                        .offset(
                            x: CGFloat(60 + index * 30) * cos(CGFloat(index) * .pi / 2),
                            y: CGFloat(60 + index * 30) * sin(CGFloat(index) * .pi / 2)
                        )
                }
            }
        }
        .onAppear {
            if isScanning {
                startAnimations()
            }
        }
        .onChange(of: isScanning) { scanning in
            if scanning {
                startAnimations()
            }
        }
    }

    private func startAnimations() {
        withAnimation(.linear(duration: 2).repeatForever(autoreverses: false)) {
            rotation = 360
        }

        for index in 0..<3 {
            withAnimation(.easeOut(duration: 1.5).repeatForever(autoreverses: false).delay(Double(index) * 0.3)) {
                pulseScale[index] = 3
            }
        }
    }
}

// MARK: - Device Card
struct DeviceCardView: View {
    let device: DiscoveredDevice
    let onConnect: () -> Void

    @State private var isPressed = false

    var body: some View {
        Button(action: onConnect) {
            HStack(spacing: 16) {
                // Device icon
                ZStack {
                    Circle()
                        .fill(AppTheme.purple50)
                        .frame(width: 56, height: 56)

                    Image(systemName: "eyeglasses")
                        .font(.system(size: 24))
                        .foregroundColor(AppTheme.purple500)
                }

                // Device info
                VStack(alignment: .leading, spacing: 6) {
                    Text(device.name)
                        .font(.headline)
                        .foregroundColor(AppTheme.gray900)

                    if !device.macAddress.isEmpty {
                        Text(device.macAddress)
                            .font(.caption)
                            .foregroundColor(AppTheme.gray500)
                    }

                    // Signal indicator
                    HStack(spacing: 4) {
                        ForEach(0..<4, id: \.self) { index in
                            RoundedRectangle(cornerRadius: 1)
                                .fill(index < 3 ? AppTheme.emerald500 : AppTheme.gray200)
                                .frame(width: 4, height: CGFloat(4 + index * 3))
                        }
                        Text("Good Signal")
                            .font(.caption2)
                            .foregroundColor(AppTheme.emerald600)
                            .padding(.leading, 4)
                    }
                }

                Spacer()

                // Pair button
                Text("Pair")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(.white)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                    .background(AppTheme.gray900)
                    .cornerRadius(100)
            }
            .cardStyle()
        }
        .buttonStyle(PlainButtonStyle())
        .scaleEffect(isPressed ? 0.98 : 1.0)
        .animation(.spring(response: 0.3, dampingFraction: 0.6), value: isPressed)
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in isPressed = true }
                .onEnded { _ in isPressed = false }
        )
    }
}

// MARK: - Gallery Screen (placeholder, uses existing AIGalleryView)
struct GalleryScreen: View {
    let onBack: () -> Void

    var body: some View {
        AIGalleryView()
            .overlay(alignment: .topLeading) {
                Button(action: onBack) {
                    HStack(spacing: 8) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 16, weight: .semibold))
                        Text("Back")
                            .fontWeight(.medium)
                    }
                    .foregroundColor(AppTheme.gray700)
                    .padding(.horizontal, 24)
                    .padding(.top, 16)
                }
            }
    }
}

// MARK: - Settings Screen
struct SettingsScreen: View {
    @ObservedObject var viewModel: ContentViewModel
    let onBack: () -> Void
    let onDisconnect: () -> Void

    @State private var voiceWakeupEnabled = false
    @State private var wearingDetectionEnabled = false
    @State private var showingVersionInfo = false

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 24) {
                // Header
                HStack {
                    Button(action: onBack) {
                        HStack(spacing: 8) {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 16, weight: .semibold))
                            Text("Back")
                                .fontWeight(.medium)
                        }
                        .foregroundColor(AppTheme.gray700)
                    }

                    Spacer()
                }
                .padding(.horizontal, 24)
                .padding(.top, 16)

                // Title
                VStack(spacing: 8) {
                    Text("Settings")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(AppTheme.gray900)

                    Text(viewModel.connectedDeviceName)
                        .font(.subheadline)
                        .foregroundColor(AppTheme.gray600)
                }
                .padding(.bottom, 8)

                // Device Info Card
                VStack(spacing: 16) {
                    HStack {
                        Text("Device Information")
                            .font(.headline)
                            .foregroundColor(AppTheme.gray900)
                        Spacer()
                    }

                    Divider()

                    SettingsInfoRow(label: "Hardware Version", value: viewModel.bluetoothManager.deviceInfo.hardwareVersion)
                    SettingsInfoRow(label: "Firmware Version", value: viewModel.bluetoothManager.deviceInfo.firmwareVersion)
                    SettingsInfoRow(label: "WiFi Hardware", value: viewModel.bluetoothManager.deviceInfo.hardwareWiFiVersion)
                    SettingsInfoRow(label: "WiFi Firmware", value: viewModel.bluetoothManager.deviceInfo.firmwareWiFiVersion)
                    SettingsInfoRow(label: "MAC Address", value: viewModel.bluetoothManager.deviceInfo.macAddress)
                }
                .cardStyle()
                .padding(.horizontal, 24)

                // Features Card
                VStack(spacing: 16) {
                    HStack {
                        Text("Features")
                            .font(.headline)
                            .foregroundColor(AppTheme.gray900)
                        Spacer()
                    }

                    Divider()

                    SettingsToggleRow(
                        icon: "waveform.and.mic",
                        title: "Voice Wakeup",
                        subtitle: "Wake glasses with voice command",
                        isOn: $voiceWakeupEnabled,
                        onChange: { enabled in
                            viewModel.bluetoothManager.setVoiceWakeup(enabled: enabled) { _ in }
                        }
                    )

                    SettingsToggleRow(
                        icon: "person.fill.checkmark",
                        title: "Wearing Detection",
                        subtitle: "Auto sleep when not worn",
                        isOn: $wearingDetectionEnabled,
                        onChange: { enabled in
                            viewModel.bluetoothManager.setWearingDetection(enabled: enabled) { _ in }
                        }
                    )
                }
                .cardStyle()
                .padding(.horizontal, 24)

                // Disconnect Button
                Button(action: onDisconnect) {
                    HStack {
                        Image(systemName: "wifi.slash")
                        Text("Disconnect Device")
                            .fontWeight(.semibold)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(AppTheme.red50)
                    .foregroundColor(AppTheme.red600)
                    .cornerRadius(16)
                }
                .padding(.horizontal, 24)

                Spacer(minLength: 40)
            }
        }
        .onAppear {
            loadSettings()
        }
    }

    private func loadSettings() {
        viewModel.bluetoothManager.getVoiceWakeupStatus { enabled in
            voiceWakeupEnabled = enabled
        }
        viewModel.bluetoothManager.getWearingDetectionStatus { enabled in
            wearingDetectionEnabled = enabled
        }
        viewModel.bluetoothManager.getMacAddress()
        viewModel.bluetoothManager.getVersionInfo()
    }
}

struct SettingsInfoRow: View {
    let label: String
    let value: String

    var body: some View {
        HStack {
            Text(label)
                .font(.subheadline)
                .foregroundColor(AppTheme.gray600)
            Spacer()
            Text(value.isEmpty ? "---" : value)
                .font(.subheadline)
                .fontWeight(.medium)
                .foregroundColor(AppTheme.gray900)
        }
    }
}

struct SettingsToggleRow: View {
    let icon: String
    let title: String
    let subtitle: String
    @Binding var isOn: Bool
    let onChange: (Bool) -> Void

    var body: some View {
        HStack(spacing: 16) {
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(AppTheme.gray50)
                    .frame(width: 44, height: 44)

                Image(systemName: icon)
                    .font(.system(size: 18))
                    .foregroundColor(AppTheme.gray700)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(AppTheme.gray900)

                Text(subtitle)
                    .font(.caption)
                    .foregroundColor(AppTheme.gray500)
            }

            Spacer()

            Toggle("", isOn: $isOn)
                .labelsHidden()
                .onChange(of: isOn) { newValue in
                    onChange(newValue)
                }
        }
    }
}

#Preview {
    ContentView()
}
