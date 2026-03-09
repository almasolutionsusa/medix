//
//  MedixApp.swift
//  Medix
//
//  Created by Nadir Zohar on 4/16/25.
//

import SwiftUI
import SwiftData

@main
struct MedixApp: App {
//    @StateObject private var bluetoothManager = BluetoothManager()
    
    @StateObject private var bt = BluetoothManager()
    @StateObject private var themeManager = ThemeManager()

       var body: some Scene {
           WindowGroup {
               NavigationStack {
                   DashboardView()
               }
               .environmentObject(bt)
               .environmentObject(themeManager)
               .modelContainer(container)
               .onAppear {
                   themeManager.applyStoredFilters()
               }

//               DeviceListView()
//                   .environmentObject(bt)
           }
       }

    private let container: ModelContainer = {
        let schema = Schema([PatientModel.self, ECGRecording.self])
        // you can add more model types here if needed
        return try! ModelContainer(for: schema)
    }()

//    var body: some Scene {
//        WindowGroup {
//            NavigationStack {
//                DashboardView()
//            }
////            .environmentObject(bluetoothManager)
//            .modelContainer(container)
//        }
//    }
}
