//
//  DashboardView.swift
//  Medix
//
//  Created by Nadir Zohar on 4/16/25.
//


import SwiftUI
import SwiftData
import CoreBluetooth

struct DashboardView: View {
    let gridItems = [GridItem(.flexible()), GridItem(.flexible())]
    
    @EnvironmentObject private var bt: BluetoothManager
    @EnvironmentObject private var theme: ThemeManager
    @EnvironmentObject private var authManager: AuthManager
    @State private var showDeviceSheet = false
    @State private var goToEKG = false

    @Query(sort: \PatientModel.lastName, order: .forward)
    private var patients: [PatientModel]

    @Query(sort: \ECGRecording.recordingDate, order: .reverse)
    private var recordings: [ECGRecording]

    @ViewBuilder
    private var dashboardTiles: some View {
        // EKG tile
        GeometryReader { tileGeo in
            let innerHeight = tileGeo.size.height * 0.30

            VStack(spacing: 8) {
                // Top row: connection indicator (66%) + connect/disconnect (33%)
                GeometryReader { rowGeo in
                    let indicatorWidth = max(0, rowGeo.size.width * 0.66 - 4)
                    let buttonWidth = max(0, rowGeo.size.width * 0.34 - 4)

                    HStack(spacing: 8) {
                        // Connection indicator bar
                        HStack(spacing: 10) {
                            Circle()
                                .fill(bt.isConnected ? theme.statusPositive : theme.statusError)
                                .frame(width: 20, height: 20)
                            if bt.isConnected {
                                Text("Connected to \(bt.connectedDeviceName ?? "Device")")
                                    .font(.subheadline)
                                    .fontWeight(.bold)
                                    .foregroundColor(theme.textOnAccent)
                                    .lineLimit(1)
                            } else {
                                Text("Disconnected")
                                    .font(.subheadline)
                                    .fontWeight(.bold)
                                    .foregroundColor(theme.textOnAccent)
                            }
                            Spacer()
                        }
                        .padding(.horizontal, 14)
                        .frame(width: indicatorWidth, height: rowGeo.size.height)
                        .background(
                            RoundedRectangle(cornerRadius: 12)
                                .fill(theme.surface.opacity(0.3))
                        )

                        // Connect / Disconnect button
                        Button {
                            if bt.isConnected {
                                bt.disconnect()
                            } else {
                                showDeviceSheet = true
                            }
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: bt.isConnected ? "xmark" : "antenna.radiowaves.left.and.right")
                                    .font(.subheadline)
                                    .fontWeight(.bold)
                                Text(bt.isConnected ? "Disconnect" : "Connect")
                                    .font(.caption)
                                    .fontWeight(.bold)
                            }
                            .foregroundColor(theme.textOnAccent)
                            .frame(width: buttonWidth, height: rowGeo.size.height)
                            .background(
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(bt.isConnected ? theme.secondary : theme.accent)
                            )
                        }
                    }
                }
                .frame(height: innerHeight)
                .padding(.horizontal, 10)
                .padding(.top, 10)

                // EKG content – tappable to navigate
                NavigationLink(destination: EKGView()) {
                    VStack(spacing: 10) {
                        Text("EKG")
                            .font(.title)
                            .foregroundColor(theme.textOnAccent)
                            .bold()
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
                    .padding(.bottom, 10)
                }
            }
            .frame(width: tileGeo.size.width, height: tileGeo.size.height)
        }
        .frame(minHeight: 144)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(theme.tileColor1)
        )

        // Patients tile
        NavigationLink(destination: PatientsListView()) {
            GeometryReader { tileGeo in
                let innerHeight = tileGeo.size.height * 0.30

                VStack(spacing: 8) {
                    // Info bar
                    HStack(spacing: 8) {
                        Image(systemName: "person.2.fill")
                            .font(.caption)
                            .foregroundColor(theme.textOnAccent)
                        Text("\(patients.count) saved")
                            .font(.caption)
                            .fontWeight(.bold)
                            .foregroundColor(theme.textOnAccent)
                        Spacer()
                    }
                    .padding(.horizontal, 14)
                    .frame(maxWidth: .infinity)
                    .frame(height: innerHeight)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(theme.textOnAccent.opacity(0.15))
                    )
                    .padding(.horizontal, 10)
                    .padding(.top, 10)

                    // Patients content
                    VStack(spacing: 10) {
                        Text("Patients")
                            .font(.title)
                            .foregroundColor(theme.textOnAccent)
                            .bold()
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
                    .padding(.bottom, 10)
                }
                .frame(width: tileGeo.size.width, height: tileGeo.size.height)
            }
            .frame(minHeight: 120)
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .fill(theme.tileColor2)
            )
        }

        // Recording History tile
        NavigationLink(destination: RecordingHistoryView()) {
            GeometryReader { tileGeo in
                let innerHeight = tileGeo.size.height * 0.30

                VStack(spacing: 8) {
                    // Info bar
                    HStack(spacing: 8) {
                        Image(systemName: "doc.text.fill")
                            .font(.caption)
                            .foregroundColor(theme.textOnAccent)
                        Text("\(recordings.count) exam\(recordings.count == 1 ? "" : "s") saved")
                            .font(.caption)
                            .fontWeight(.bold)
                            .foregroundColor(theme.textOnAccent)
                        if let lastDate = recordings.first?.recordingDate {
                            Text("- Last: \(lastDate, style: .date)")
                                .font(.caption)
                                .foregroundColor(theme.textOnAccent.opacity(0.7))
                                .lineLimit(1)
                        }
                        Spacer()
                    }
                    .padding(.horizontal, 14)
                    .frame(maxWidth: .infinity)
                    .frame(height: innerHeight)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(theme.textOnAccent.opacity(0.15))
                    )
                    .padding(.horizontal, 10)
                    .padding(.top, 10)

                    // Recording History content
                    VStack(spacing: 10) {
                        Text("Recording History")
                            .font(.title)
                            .foregroundColor(theme.textOnAccent)
                            .bold()
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
                    .padding(.bottom, 10)
                }
                .frame(width: tileGeo.size.width, height: tileGeo.size.height)
            }
            .frame(minHeight: 120)
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .fill(theme.tileColor3)
            )
        }
    }

    var body: some View {
        ZStack {
            theme.background.ignoresSafeArea()

            GeometryReader { geo in
                let isLandscape = geo.size.width > geo.size.height

                VStack(spacing: 20) {
                    // Header tile: settings + facility name + logout
                    HStack(spacing: 0) {
                        NavigationLink(destination: SettingsView()) {
                            HStack {
                                Image(systemName: "gearshape.fill")
                                    .font(.title2)
                                    .foregroundColor(theme.textOnAccent)

                                Spacer()

                                Text(theme.facilityName.isEmpty ? "Medix" : theme.facilityName)
                                    .font(.title2)
                                    .bold()
                                    .foregroundColor(theme.textOnAccent)

                                Spacer()
                            }
                        }

                        if authManager.loginEnabled {
                            Button {
                                authManager.logout()
                            } label: {
                                Image(systemName: "rectangle.portrait.and.arrow.right")
                                    .font(.title3)
                                    .foregroundColor(theme.textOnAccent.opacity(0.7))
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 16)
                    .background(
                        RoundedRectangle(cornerRadius: 20)
                            .fill(theme.surface)
                    )

                    if isLandscape {
                        HStack(spacing: 20) {
                            dashboardTiles
                        }
                        .frame(maxHeight: .infinity)
                    } else {
                        VStack(spacing: 20) {
                            dashboardTiles
                        }
                        .frame(maxHeight: .infinity)
                    }
                }
                .padding()
            }
        }
        .sheet(isPresented: $showDeviceSheet) {
            DeviceListModal()
                .environmentObject(bt)
                .environmentObject(theme)
        }
    }
}

/// A simplified content-only version of your tile
struct DashboardTileContent: View {
    @EnvironmentObject private var theme: ThemeManager
    let title: String
    let systemImage: String

    var body: some View {
        VStack {
            Image(systemName: systemImage)
                .font(.largeTitle)
                .foregroundColor(theme.textOnAccent)
            Text(title)
                .foregroundColor(theme.textOnAccent)
                .font(.headline)
        }
        .frame(maxWidth: .infinity, minHeight: 100)
        .background(theme.accent.cornerRadius(12))
    }
}

struct DashboardTile<Destination: View>: View {
    @EnvironmentObject private var theme: ThemeManager
    let title: String
    let destination: Destination
    var color: Color = .blue

    var body: some View {
        NavigationLink(destination: destination) {
            Text(title)
                .foregroundColor(theme.textOnAccent)
                .bold()
                .frame(maxWidth: .infinity, minHeight: 120)
                .background(
                    RoundedRectangle(cornerRadius: 20)
                        .fill(color)
                )
        }
    }
}

struct IconButton: View {
    @EnvironmentObject private var theme: ThemeManager
    let iconName: String
    let color: Color

    var body: some View {
        Image(systemName: iconName)
            .resizable()
            .scaledToFit()
            .frame(width: 24, height: 24)
            .foregroundColor(theme.textOnAccent)
            .padding()
            .background(color)
            .frame(width: 60, height: 60)
            .cornerRadius(14)
    }
}

struct SettingsView: View {
    @EnvironmentObject private var theme: ThemeManager
    @EnvironmentObject private var bt: BluetoothManager
    @EnvironmentObject private var authManager: AuthManager
    @State private var showFacilityName = false
    @State private var showAppearancePicker = false
    @State private var showLowPassPicker = false
    @State private var showACNotchPicker = false
    @State private var showEMGPicker = false
    @State private var showDemoPasswordPrompt = false
    @State private var demoPasswordInput = ""

    var body: some View {
        List {
            // MARK: - Facility
            Section("Facility") {
                Button {
                    showFacilityName = true
                } label: {
                    SettingsTile(
                        title: "Facility Name",
                        value: theme.facilityName.isEmpty ? "Not Set" : theme.facilityName,
                        icon: "building.2"
                    )
                }
            }

            // MARK: - Device
            Section("Device") {
                Toggle(isOn: Binding(
                    get: { theme.demoDataEnabled },
                    set: { newValue in
                        if newValue {
                            demoPasswordInput = ""
                            showDemoPasswordPrompt = true
                        } else {
                            theme.demoDataEnabled = false
                            bt.disconnectDemo()
                        }
                    }
                )) {
                    HStack(spacing: 10) {
                        Image(systemName: "waveform.path")
                            .foregroundColor(.secondary)
                            .frame(width: 24)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Demo Data")
                                .font(.headline)
                                .foregroundColor(.primary)
                            Text(theme.demoDataEnabled ? "Enabled" : "Disabled")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }
                    }
                }
                .tint(theme.accent)
            }

            // MARK: - Filters
            Section("Filters") {
                Button {
                    showLowPassPicker = true
                } label: {
                    SettingsTile(
                        title: "Low-Pass Filter",
                        value: theme.lowPassDisplayName,
                        icon: "waveform.badge.minus"
                    )
                }

                Button {
                    showACNotchPicker = true
                } label: {
                    SettingsTile(
                        title: "AC Notch Filter",
                        value: theme.acNotchDisplayName,
                        icon: "bolt.slash"
                    )
                }

                Button {
                    showEMGPicker = true
                } label: {
                    SettingsTile(
                        title: "EMG Filter",
                        value: theme.emgDisplayName,
                        icon: "figure.walk"
                    )
                }
            }

            // MARK: - Analysis
            Section("Analysis") {
                Toggle(isOn: Binding(
                    get: { theme.minnesotaCodeEnabled },
                    set: { theme.minnesotaCodeEnabled = $0 }
                )) {
                    HStack(spacing: 10) {
                        Image(systemName: "doc.text.magnifyingglass")
                            .foregroundColor(.secondary)
                            .frame(width: 24)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Minnesota Code")
                                .font(.headline)
                                .foregroundColor(.primary)
                            Text(theme.minnesotaCodeEnabled ? "Enabled" : "Disabled")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }
                    }
                }
                .tint(theme.accent)
            }

            // MARK: - Appearance
            Section("Appearance") {
                Button {
                    showAppearancePicker = true
                } label: {
                    HStack {
                        HStack(spacing: 10) {
                            Image(systemName: "paintpalette")
                                .foregroundColor(.secondary)
                                .frame(width: 24)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Appearance")
                                    .font(.headline)
                                    .foregroundColor(.primary)
                                Text(theme.currentTheme.displayName)
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                            }
                        }

                        Spacer()

                        HStack(spacing: 3) {
                            ForEach(0..<5, id: \.self) { i in
                                Circle()
                                    .fill(theme.currentTheme.colors[i])
                                    .frame(width: 14, height: 14)
                                    .overlay(
                                        Circle()
                                            .stroke(Color.gray.opacity(0.3), lineWidth: 0.5)
                                    )
                            }
                        }

                        Image(systemName: "chevron.right")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding(.vertical, 4)
                }
            }

            // MARK: - Account
            Section("Account") {
                Toggle(isOn: Binding(
                    get: { authManager.loginEnabled },
                    set: { authManager.loginEnabled = $0 }
                )) {
                    HStack(spacing: 10) {
                        Image(systemName: "lock.shield")
                            .foregroundColor(.secondary)
                            .frame(width: 24)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Login Required")
                                .font(.headline)
                                .foregroundColor(.primary)
                            Text(authManager.loginEnabled ? "Enabled" : "Disabled")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }
                    }
                }
                .tint(theme.accent)
            }
        }
        .navigationTitle("Settings")
        .sheet(isPresented: $showFacilityName) {
            FacilityNameModal()
                .environmentObject(theme)
        }
        .sheet(isPresented: $showAppearancePicker) {
            AppearancePickerModal()
                .environmentObject(theme)
        }
        .sheet(isPresented: $showLowPassPicker) {
            FilterPickerModal(
                title: "Low-Pass Filter",
                options: [
                    (0, "Off"),
                    (40, "40 Hz"),
                    (70, "70 Hz"),
                    (100, "100 Hz")
                ],
                selection: Binding(
                    get: { theme.lowPassFilter },
                    set: { theme.lowPassFilter = $0 }
                )
            )
        }
        .sheet(isPresented: $showACNotchPicker) {
            FilterPickerModal(
                title: "AC Notch Filter",
                options: [
                    (0, "Off"),
                    (50, "50 Hz"),
                    (60, "60 Hz")
                ],
                selection: Binding(
                    get: { theme.acNotchFilter },
                    set: { theme.acNotchFilter = $0 }
                )
            )
        }
        .sheet(isPresented: $showEMGPicker) {
            FilterPickerModal(
                title: "EMG Filter",
                options: [
                    (0, "Off"),
                    (1, "Weak"),
                    (2, "Strong")
                ],
                selection: Binding(
                    get: { theme.emgFilter },
                    set: { theme.emgFilter = $0 }
                )
            )
        }
        .alert("Demo Mode Password", isPresented: $showDemoPasswordPrompt) {
            TextField("Enter password", text: $demoPasswordInput)
                .autocorrectionDisabled()
            Button("Cancel", role: .cancel) {}
            Button("Enable") {
                if demoPasswordInput == "842784" {
                    theme.demoDataEnabled = true
                }
            }
        } message: {
            Text("Enter the password to enable demo mode.")
        }
    }
}

// MARK: - Settings Tile

struct SettingsTile: View {
    let title: String
    let value: String
    let icon: String

    var body: some View {
        HStack {
            HStack(spacing: 10) {
                Image(systemName: icon)
                    .foregroundColor(.secondary)
                    .frame(width: 24)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.headline)
                        .foregroundColor(.primary)
                    Text(value)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
            }

            Spacer()

            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Facility Name Modal

struct FacilityNameModal: View {
    @EnvironmentObject private var theme: ThemeManager
    @Environment(\.dismiss) private var dismiss
    @State private var name: String = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Facility Name") {
                    TextField("Enter facility name", text: $name)
                        .autocorrectionDisabled()
                }
            }
            .navigationTitle("Facility Name")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        theme.facilityName = name
                        dismiss()
                    }
                }
            }
            .onAppear {
                name = theme.facilityName
            }
        }
    }
}

// MARK: - Filter Picker Modal

struct FilterPickerModal: View {
    let title: String
    let options: [(value: Int, label: String)]
    @Binding var selection: Int
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                ForEach(options, id: \.value) { option in
                    Button {
                        selection = option.value
                    } label: {
                        HStack {
                            Text(option.label)
                                .foregroundColor(.primary)
                            Spacer()
                            if selection == option.value {
                                Image(systemName: "checkmark")
                                    .foregroundColor(.accentColor)
                            }
                        }
                    }
                }
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

// MARK: - Appearance Picker Modal

struct AppearancePickerModal: View {
    @EnvironmentObject private var theme: ThemeManager
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                ForEach(AppTheme.allCases) { appTheme in
                    Button {
                        theme.currentTheme = appTheme
                    } label: {
                        HStack(spacing: 12) {
                            HStack(spacing: 4) {
                                ForEach(0..<5, id: \.self) { i in
                                    Circle()
                                        .fill(appTheme.colors[i])
                                        .frame(width: 20, height: 20)
                                        .overlay(
                                            Circle()
                                                .stroke(Color.gray.opacity(0.3), lineWidth: 0.5)
                                        )
                                }
                            }

                            VStack(alignment: .leading, spacing: 2) {
                                Text(appTheme.displayName)
                                    .foregroundColor(.primary)
                                    .fontWeight(.medium)
                                Text(appTheme.description)
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                    .lineLimit(1)
                            }

                            Spacer()

                            if theme.currentTheme == appTheme {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundColor(theme.accent)
                                    .font(.title3)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
            .navigationTitle("Appearance")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

struct BloodPressureView: View { var body: some View { Text("Blood Pressure") } }
struct RespirationsView: View { var body: some View { Text("Respirations") } }
struct HeartRateView: View { var body: some View { Text("Heart Rate") } }
struct HeightView: View { var body: some View { Text("Height") } }
struct OxygenSaturationView: View { var body: some View { Text("Oxygen Saturation") } }
struct TemperatureView: View { var body: some View { Text("Temperature") } }
struct WeightView: View { var body: some View { Text("Weight") } }
