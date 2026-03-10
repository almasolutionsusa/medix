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
    @StateObject private var authManager = AuthManager()

       var body: some Scene {
           WindowGroup {
               Group {
                   if authManager.isAuthenticated {
                       NavigationStack {
                           DashboardView()
                       }
                       .environmentObject(bt)
                   } else {
                       LoginView()
                   }
               }
               .environmentObject(themeManager)
               .environmentObject(authManager)
               .modelContainer(container)
               .onAppear {
                   themeManager.applyStoredFilters()
                   authManager.checkExistingSession()
               }
           }
       }

    private let container: ModelContainer = {
        let schema = Schema([PatientModel.self, ECGRecording.self])
        let config = ModelConfiguration(schema: schema)
        do {
            return try ModelContainer(for: schema, configurations: [config])
        } catch {
            // Migration failed — delete corrupt store and retry
            let fm = FileManager.default
            let storeURL = config.url
            try? fm.removeItem(at: storeURL)
            try? fm.removeItem(at: storeURL.appendingPathExtension("wal"))
            try? fm.removeItem(at: storeURL.appendingPathExtension("shm"))
            return try! ModelContainer(for: schema, configurations: [config])
        }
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
