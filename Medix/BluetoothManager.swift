import Foundation
import vhMedicalServices
import vhECGTrendModule

class BluetoothManager: NSObject, ObservableObject, vhiCVBleManagerDelegate {
    @Published var availableDevices: [String] = []
    @Published var isScanning = false
    @Published var isConnected = false
    @Published var connectedDeviceName: String?
    @Published var heartRate: Int = 0
    @Published var connectionError: String?
    @Published var showConnectionError = false
    @Published var lastConnectedDeviceName: String?
    @Published var isConnecting = false
    @Published var batteryLevel: Int = 0
    private var bleManager: vhiCVBleManager!
    private var collectStartDate = Date()

    var samplingRate: Int {
        Int(bleManager.rate)
    }

    override init() {
        super.init()
        bleManager = vhiCVBleManager()
        bleManager.delegate = self
    }

    /// Whether the SDK has an active BLE device connection
    private var hasBLEConnection: Bool {
        bleManager.isReady
    }

    func startScan() {
        availableDevices.removeAll()
        isScanning = true
        // If in demo mode, clean up demo state without touching SDK
        if isDemoMode {
            disconnectDemo()
        }
        // If a real BLE device was previously connected, disconnect first so the
        // SDK releases the peripheral and the scanner can re-discover it
        if hasBLEConnection {
            bleManager.disConnect { [weak self] _ in
                DispatchQueue.main.async {
                    self?.isConnected = false
                    self?.connectedDeviceName = nil
                }
            }
        } else {
            isConnected = false
            connectedDeviceName = nil
        }
        bleManager.startScan()
    }

    func stopScan() {
        isScanning = false
        bleManager.stopScan()
    }

    func connect(to name: String) {
        isConnecting = true
        collectStartDate = Date()
        bleManager.connect(name, isAutoCollect: true)
        connectedDeviceName = name
        stopScan()
    }

    func cancelConnection() {
        isConnecting = false
        connectedDeviceName = nil
        if hasBLEConnection {
            bleManager.disConnect { _ in }
        }
    }

    func disconnect() {
        if isDemoMode {
            disconnectDemo()
            return
        }
        guard hasBLEConnection else {
            isConnected = false
            isConnecting = false
            connectedDeviceName = nil
            return
        }
        bleManager.disConnect { [weak self] error in
            DispatchQueue.main.async {
                self?.isConnected = false
                self?.isConnecting = false
                self?.connectedDeviceName = nil
            }
        }
    }

    // MARK: - Demo Mode

    @Published var isDemoMode = false
    private var demoTimer: Timer?

    func connectDemo() {
        isDemoMode = true
        isConnected = true
        connectedDeviceName = "Demo Device"
        startDemoData()
    }

    func disconnectDemo() {
        isDemoMode = false
        isConnected = false
        connectedDeviceName = nil
        demoTimer?.invalidate()
        demoTimer = nil
    }

    private func startDemoData() {
        // Generate simulated 12-lead ECG data at ~500 Hz, delivering batches at 25 Hz
        var sampleIndex: Double = 0
        let rate: Double = 500
        let batchSize = Int(rate / 25) // 20 samples per batch

        demoTimer = Timer.scheduledTimer(withTimeInterval: 1.0 / 25.0, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            var batch: [[NSNumber]] = Array(repeating: [], count: 12)
            for _ in 0..<batchSize {
                let t = sampleIndex / rate
                // Simple simulated heartbeat waveform
                let phase = t.truncatingRemainder(dividingBy: 0.8) // ~75 bpm
                let qrs: Double
                if phase < 0.04 {
                    qrs = -200 * sin(.pi * phase / 0.04)
                } else if phase < 0.08 {
                    qrs = 1200 * sin(.pi * (phase - 0.04) / 0.04)
                } else if phase < 0.12 {
                    qrs = -300 * sin(.pi * (phase - 0.08) / 0.04)
                } else if phase >= 0.28 && phase < 0.44 {
                    qrs = 200 * sin(.pi * (phase - 0.28) / 0.16)
                } else {
                    qrs = 0
                }

                for lead in 0..<12 {
                    let scale: Double
                    switch lead {
                    case 0: scale = 1.0   // I
                    case 1: scale = 1.2   // II
                    case 2: scale = 0.3   // III
                    case 3: scale = -0.8  // aVR
                    case 4: scale = 0.5   // aVL
                    case 5: scale = 0.7   // aVF
                    case 6: scale = 0.9   // V1
                    case 7: scale = 1.5   // V2
                    case 8: scale = 1.8   // V3
                    case 9: scale = 1.6   // V4
                    case 10: scale = 1.3  // V5
                    case 11: scale = 1.0  // V6
                    default: scale = 1.0
                    }
                    batch[lead].append(NSNumber(value: qrs * scale))
                }
                sampleIndex += 1
            }

            DispatchQueue.main.async {
                ECGViewManager.shared.addECGData(batch)
                self.heartRate = 75
            }
        }
    }

    // MARK: - Delegate Methods

    func icvBleManager(_ manager: vhiCVBleManager, connecting status: vhiCVBleConnectStatus) {
        DispatchQueue.main.async {
            print("BLE connection status: \(status.rawValue)")
            switch status {
            case .connecting, .discoverCharacteristics, .discoverDescriptorsForCharacteristic,
                 .buildCredits, .initDevice, .initDeviceAgain:
                // Intermediate connecting states — keep isConnecting true
                break
            case .connected:
                self.isConnecting = false
                self.isConnected = true
                // Set up filters with device rate and uVpb
                vhECGFiltersLib.shared().setFilterWithRate(manager.rate, uVpb: manager.uVpb)
                // Set ECG view sampling rate
                ECGViewManager.shared.ecgView?.ecg_rate = Float(manager.rate)
                ECGViewManager.shared.ecgView?.cleanControlCache()
                // Stop scanning once connected
                manager.stopScan()
            case .disconnected:
                self.isConnecting = false
                self.isConnected = false
                self.connectedDeviceName = nil
            case .disconnectedError:
                self.isConnecting = false
                self.isConnected = false
                self.lastConnectedDeviceName = self.connectedDeviceName
                self.connectionError = "The connection has timed out unexpectedly."
                self.showConnectionError = true
                self.connectedDeviceName = nil
            case .lostDevice:
                self.isConnecting = false
                self.isConnected = false
                self.lastConnectedDeviceName = self.connectedDeviceName
                self.connectionError = "Lost connection to the device."
                self.showConnectionError = true
                self.connectedDeviceName = nil
            @unknown default:
                print("Unknown BLE status: \(status.rawValue)")
                break
            }
        }
    }

    func icvBleManager(_ manager: vhiCVBleManager, foundDeviceName name: String) {
        DispatchQueue.main.async {
            if !self.availableDevices.contains(name) {
                self.availableDevices.append(name)
            }
        }
    }

    func icvBleManager(_ manager: vhiCVBleManager, lostDeviceName name: String) {
        DispatchQueue.main.async {
            self.availableDevices.removeAll { $0 == name }
        }
    }

    func icvBleManager(_ manager: vhiCVBleManager, data ECGs: [[NSNumber]]!) {
        DispatchQueue.main.async {
            ECGViewManager.shared.addECGData(ECGs)
        }
    }

    func icvBleManager(_ manager: vhiCVBleManager, heartBeatRate hbr: Int32) {
        DispatchQueue.main.async {
            self.heartRate = Int(hbr)
        }
    }

    func icvBleManager(_ manager: vhiCVBleManager, dataError error: (any Error)!) {
        let elapsed = Date().timeIntervalSince(collectStartDate)
        if elapsed > 1 {
            print("ECG data error: \(error.localizedDescription)")
        }
        // Data package length mismatch errors are normal within the first second after starting collection
    }

    func icvBleManager(_ manager: vhiCVBleManager, battery value: Int32) {
        DispatchQueue.main.async {
            self.batteryLevel = Int(value)
        }
    }

    func icvBleManager(_ manager: vhiCVBleManager, updateLeadWithI linked_I: Bool, ii linked_II: Bool, iii linked_III: Bool, aVR linked_aVR: Bool, aVL linked_aVL: Bool, aVF linked_aVF: Bool, v1 linked_V1: Bool, v2 linked_V2: Bool, v3 linked_V3: Bool, v4 linked_V4: Bool, v5 linked_V5: Bool, v6 linked_V6: Bool) {
        let leadStatus: [NSNumber] = [
            NSNumber(value: linked_I),
            NSNumber(value: linked_II),
            NSNumber(value: linked_III),
            NSNumber(value: linked_aVR),
            NSNumber(value: linked_aVL),
            NSNumber(value: linked_aVF),
            NSNumber(value: linked_V1),
            NSNumber(value: linked_V2),
            NSNumber(value: linked_V3),
            NSNumber(value: linked_V4),
            NSNumber(value: linked_V5),
            NSNumber(value: linked_V6)
        ]
        DispatchQueue.main.async {
            ECGViewManager.shared.ecgView?.ecg_lead_status = leadStatus
        }
    }
}
