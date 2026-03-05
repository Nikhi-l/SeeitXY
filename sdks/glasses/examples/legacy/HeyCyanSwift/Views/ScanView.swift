//
//  ScanView.swift
//  HeyCyanSwift
//
//  Modern device scanning UI with premium design
//

import SwiftUI
import GlassesFramework

struct ScanView: View {
    @ObservedObject var bluetoothManager = GlassesSDK.bluetoothManager
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            // Background
            AppTheme.backgroundGradient
                .ignoresSafeArea()

            VStack(spacing: 0) {
                // Header
                HStack {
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
                Text("Find Glasses")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(AppTheme.gray900)
                    .padding(.bottom, 8)

                Text(bluetoothManager.isScanning
                    ? "Searching for nearby devices..."
                    : bluetoothManager.discoveredDevices.isEmpty
                        ? "No devices found"
                        : "Found \(bluetoothManager.discoveredDevices.count) device(s)")
                    .font(.body)
                    .foregroundColor(AppTheme.gray600)
                    .padding(.bottom, 32)

                // Scanning Animation
                if bluetoothManager.isScanning {
                    ScanningAnimation()
                        .frame(height: 200)
                        .padding(.bottom, 32)
                }

                // Device List
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 12) {
                        ForEach(bluetoothManager.discoveredDevices) { device in
                            ModernDeviceCard(device: device) {
                                connectToDevice(device)
                            }
                        }
                    }
                    .padding(.horizontal, 24)
                }

                Spacer()

                // Bottom Buttons
                VStack(spacing: 12) {
                    if !bluetoothManager.isScanning {
                        Button(action: { bluetoothManager.startScanning() }) {
                            HStack(spacing: 8) {
                                Image(systemName: "antenna.radiowaves.left.and.right")
                                Text("Scan Again")
                                    .fontWeight(.semibold)
                            }
                        }
                        .buttonStyle(AppTheme.PrimaryButtonStyle())
                    }

                    Button(action: {
                        bluetoothManager.stopScanning()
                        dismiss()
                    }) {
                        Text("Cancel")
                            .fontWeight(.medium)
                            .foregroundColor(AppTheme.gray600)
                    }
                }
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

    private func connectToDevice(_ device: DiscoveredDevice) {
        bluetoothManager.stopScanning()
        bluetoothManager.connect(to: device)
        dismiss()
    }
}

// MARK: - Scanning Animation
struct ScanningAnimation: View {
    @State private var scale1: CGFloat = 1.0
    @State private var scale2: CGFloat = 1.0
    @State private var scale3: CGFloat = 1.0

    var body: some View {
        ZStack {
            // Pulse circles
            Circle()
                .stroke(AppTheme.purple400.opacity(0.3), lineWidth: 2)
                .frame(width: 150, height: 150)
                .scaleEffect(scale1)
                .opacity(2 - scale1)

            Circle()
                .stroke(AppTheme.purple400.opacity(0.4), lineWidth: 2)
                .frame(width: 100, height: 100)
                .scaleEffect(scale2)
                .opacity(2 - scale2)

            Circle()
                .stroke(AppTheme.purple400.opacity(0.5), lineWidth: 2)
                .frame(width: 50, height: 50)
                .scaleEffect(scale3)
                .opacity(2 - scale3)

            // Center icon
            ZStack {
                Circle()
                    .fill(Color.white)
                    .frame(width: 64, height: 64)
                    .shadow(color: AppTheme.gray900.opacity(0.1), radius: 8, y: 4)

                Image(systemName: "eyeglasses")
                    .font(.system(size: 28))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [AppTheme.purple500, AppTheme.blue500],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            }
        }
        .onAppear {
            withAnimation(.easeOut(duration: 1.5).repeatForever(autoreverses: false)) {
                scale1 = 2.0
            }
            withAnimation(.easeOut(duration: 1.5).repeatForever(autoreverses: false).delay(0.3)) {
                scale2 = 2.0
            }
            withAnimation(.easeOut(duration: 1.5).repeatForever(autoreverses: false).delay(0.6)) {
                scale3 = 2.0
            }
        }
    }
}

// MARK: - Modern Device Card
struct ModernDeviceCard: View {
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

                    // Signal strength indicator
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

                // Connect button
                Text("Connect")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(.white)
                    .padding(.horizontal, 16)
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

#Preview {
    ScanView()
}
