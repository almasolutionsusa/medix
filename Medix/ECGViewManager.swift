//
//  ECGViewManager.swift
//  Medix
//
//  Created by Nadir Zohar on 5/27/25.
//


import vhECGTrendModule

class ECGViewManager {
    static let shared = ECGViewManager()
    var ecgView: vhECGRealTimeView?

    // MARK: - Recording Buffer

    private(set) var isBuffering = false
    private(set) var recordingBuffer: [[NSNumber]] = []

    func addECGData(_ data: [[NSNumber]]) {
        _ = ecgView?.add_realtime_ECG_(in_thread: data)

        if isBuffering {
            guard data.count == recordingBuffer.count else { return }
            for i in 0..<data.count {
                recordingBuffer[i].append(contentsOf: data[i])
            }
        }
    }

    func startBuffering() {
        recordingBuffer = (0..<12).map { _ in [NSNumber]() }
        isBuffering = true
    }

    @discardableResult
    func stopBuffering() -> [[NSNumber]]? {
        guard isBuffering else { return nil }
        isBuffering = false
        let captured = recordingBuffer
        recordingBuffer = []
        return captured
    }
}
