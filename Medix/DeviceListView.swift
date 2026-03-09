//
//  DeviceListView.swift
//  Medix
//
//  Created by Nadir Zohar on 5/27/25.
//


import SwiftUI

struct DeviceListView: View {
    @EnvironmentObject var bt: BluetoothManager
    @State private var isConnected = false
    @State private var selectedDevice: String?

    var body: some View {
        VStack(spacing: 20) {
            Text("Scan and Select ECG Device")
                .font(.headline)

            List(bt.availableDevices, id: \.self) { device in
                Button(device) {
                    selectedDevice = device
                    bt.connect(to: device)
                    isConnected = true
                }
            }

            Button("Scan for Devices") {
                bt.startScan()
            }
            .padding()
            .buttonStyle(.borderedProminent)

            if isConnected {
                ECGGraphPlaceholder()
                    .frame(height: 300)
            }
        }
        .padding()
    }
}