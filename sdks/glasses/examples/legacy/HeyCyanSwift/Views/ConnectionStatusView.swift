//
//  ConnectionStatusView.swift
//  HeyCyanSwift
//
//  Displays the current connection status with the glasses
//

import SwiftUI

struct ConnectionStatusView: View {
    let isConnected: Bool
    let deviceName: String
    let onSearchTapped: () -> Void

    var body: some View {
        if isConnected {
            ConnectedHeaderView(deviceName: deviceName)
        } else {
            DisconnectedView(onSearchTapped: onSearchTapped)
        }
    }
}

private struct ConnectedHeaderView: View {
    let deviceName: String

    var body: some View {
        HStack(spacing: 12) {
            // Animated connection indicator
            ZStack {
                Circle()
                    .fill(Color.green.opacity(0.2))
                    .frame(width: 44, height: 44)

                Circle()
                    .fill(Color.green)
                    .frame(width: 12, height: 12)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text("Connected")
                    .font(.caption)
                    .foregroundColor(.green)
                Text(deviceName)
                    .font(.headline)
            }

            Spacer()

            Image(systemName: "checkmark.circle.fill")
                .foregroundColor(.green)
                .font(.title2)
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.green.opacity(0.1))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(Color.green.opacity(0.3), lineWidth: 1)
                )
        )
        .padding(.horizontal)
    }
}

private struct DisconnectedView: View {
    let onSearchTapped: () -> Void

    var body: some View {
        VStack(spacing: 24) {
            // Glasses icon with pulse effect
            ZStack {
                Circle()
                    .fill(Color.cyan.opacity(0.1))
                    .frame(width: 120, height: 120)

                Circle()
                    .fill(Color.cyan.opacity(0.2))
                    .frame(width: 90, height: 90)

                Image(systemName: "eyeglasses")
                    .font(.system(size: 40))
                    .foregroundColor(.cyan)
            }

            VStack(spacing: 8) {
                Text("No Device Connected")
                    .font(.title2)
                    .fontWeight(.semibold)

                Text("Search for your HeyCyan glasses to connect")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            }

            Button(action: onSearchTapped) {
                HStack {
                    Image(systemName: "antenna.radiowaves.left.and.right")
                    Text("Search for Devices")
                        .fontWeight(.semibold)
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.cyan)
                .foregroundColor(.white)
                .cornerRadius(14)
            }
            .padding(.horizontal, 32)
        }
        .padding(.vertical, 40)
    }
}

#Preview {
    VStack(spacing: 40) {
        DisconnectedView(onSearchTapped: {})

        ConnectedHeaderView(deviceName: "M01 Glasses")
    }
}
