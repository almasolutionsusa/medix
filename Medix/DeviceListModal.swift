import SwiftUI

struct DeviceListModal: View {
    @EnvironmentObject private var bt: BluetoothManager
    @EnvironmentObject private var theme: ThemeManager
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ZStack {
                VStack(spacing: 0) {
                    if bt.availableDevices.isEmpty && !bt.isConnecting && !theme.demoDataEnabled {
                        ContentUnavailableView {
                            Label("Scanning...", systemImage: "antenna.radiowaves.left.and.right")
                        } description: {
                            Text("Looking for nearby EKG devices")
                        }
                        .frame(maxHeight: .infinity)
                    } else if !bt.isConnecting {
                        List {
                            if theme.demoDataEnabled {
                                Section("Demo") {
                                    Button {
                                        bt.connectDemo()
                                        dismiss()
                                    } label: {
                                        HStack {
                                            Image(systemName: "waveform.path")
                                                .foregroundColor(theme.accent)
                                            Text("Demo Device")
                                                .fontWeight(.medium)
                                            Spacer()
                                            Text("Simulated")
                                                .font(.caption)
                                                .foregroundColor(theme.secondaryText)
                                            Image(systemName: "chevron.right")
                                                .foregroundColor(theme.secondaryText)
                                        }
                                    }
                                }
                            }

                            if !bt.availableDevices.isEmpty {
                                Section("Nearby Devices") {
                                    ForEach(bt.availableDevices, id: \.self) { name in
                                        Button {
                                            bt.connect(to: name)
                                        } label: {
                                            HStack {
                                                Image(systemName: "heart.fill")
                                                    .foregroundColor(theme.statusError)
                                                Text(name)
                                                Spacer()
                                                Image(systemName: "chevron.right")
                                                    .foregroundColor(theme.secondaryText)
                                            }
                                        }
                                    }
                                }
                            }
                        }
                        .listStyle(.insetGrouped)
                    }
                }

                // Connecting overlay
                if bt.isConnecting {
                    VStack(spacing: 24) {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: theme.accent))
                            .scaleEffect(2.0)

                        Text("Connecting to")
                            .font(.headline)
                            .foregroundColor(theme.secondaryText)

                        Text(bt.connectedDeviceName ?? "Device")
                            .font(.title2)
                            .fontWeight(.bold)

                        Text("Please wait...")
                            .font(.subheadline)
                            .foregroundColor(theme.secondaryText)

                        Button(role: .destructive) {
                            bt.cancelConnection()
                        } label: {
                            Text("Cancel")
                                .fontWeight(.semibold)
                                .frame(width: 120, height: 44)
                                .background(theme.surface)
                                .cornerRadius(10)
                        }
                        .padding(.top, 8)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(theme.background)
                }
            }
            .navigationTitle(bt.isConnecting ? "Connecting..." : "Select EKG Device")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    if !bt.isConnecting {
                        Button("Cancel") {
                            bt.stopScan()
                            dismiss()
                        }
                    }
                }
                ToolbarItem(placement: .primaryAction) {
                    if bt.isScanning && !bt.isConnecting {
                        ProgressView()
                    }
                }
            }
            .onAppear {
                // If already connected, disconnect first so the scanner
                // can re-discover the device (or discover a new one)
                if bt.isConnected {
                    bt.disconnect()
                }
                bt.startScan()
            }
            .onDisappear {
                bt.stopScan()
            }
            .onChange(of: bt.isConnected) { _, connected in
                if connected {
                    dismiss()
                }
            }
        }
    }
}
