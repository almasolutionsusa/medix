//
//  EKGRealTimeUIView.swift
//  Medix
//
//  Created by Nadir Zohar on 5/27/25.
//


import SwiftUI
import UIKit
import vhECGTrendModule

enum ECGLeadLayout: String, CaseIterable, Identifiable {
    case twelveByOne = "12x1"
    case sixByTwo = "6x2"
    case threeByFour = "3x4"
    case limbLeads = "Limb"

    var id: String { rawValue }

    var sdkStyle: vhECGRealTimeView_Style {
        switch self {
        case .twelveByOne: return .realTimeView_Style_12x1
        case .sixByTwo: return .realTimeView_Style_6x2
        case .threeByFour: return .realTimeView_Style_3x4
        case .limbLeads: return .realTimeView_Style_limb_leads
        }
    }
}

struct EKGRealTimeUIView: UIViewRepresentable {
    var layout: ECGLeadLayout

    func makeUIView(context: Context) -> vhECGRealTimeView {
        let ecgView = vhECGRealTimeView()
        ecgView.backgroundColor = .white
        ecgView.background_color = .white
        ecgView.ecg_line_color = .black
        ecgView.lost_line_color = .red
        ecgView.ecg_line_width = 1.62
        ecgView.background_board_line_color = UIColor(red: 0.94, green: 0.56, blue: 0.56, alpha: 1.0)
        ecgView.background_board_line_width = 0.9
        ecgView.background_line_width = 0.6
        ecgView.background_line_color = UIColor(red: 0.94, green: 0.56, blue: 0.56, alpha: 0.83)
        ecgView.background_weak_line_width = 0.6
        ecgView.background_weak_line_color = UIColor(red: 1.0, green: 0.88, blue: 0.88, alpha: 1.0)
        ecgView.x_speed = 25.0
        ecgView.y_rate = 10.0
        ecgView.pix_per_mm = 6.2
        ecgView.standard_text_color = .black
        ecgView.standard_style = .auto

        // 12-lead names
        ecgView.ecg_name_array = ["I", "II", "III", "aVR", "aVL", "aVF",
                                   "V1", "V2", "V3", "V4", "V5", "V6"]
        ecgView.long_lead_name = "II"

        // Defer style assignment until the view has a valid frame (in updateUIView)

        // Register with the shared manager so BLE data flows to this view
        ECGViewManager.shared.ecgView = ecgView

        return ecgView
    }

    func updateUIView(_ uiView: vhECGRealTimeView, context: Context) {
        if uiView.style != layout.sdkStyle {
            uiView.cleanControlCache()
            uiView.style = layout.sdkStyle
        }
    }
}
