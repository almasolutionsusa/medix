//
//  ECGGraphPlaceholder.swift
//  Medix
//
//  Created by Nadir Zohar on 5/27/25.
//
import SwiftUI
import vhMedicalServices


struct ECGGraphPlaceholder: View {
    var body: some View {
        VStack {
            Text("Real-time EKG")
                .font(.headline)
            EKGRealTimeUIView(layout: .twelveByOne)
                .frame(height: 300)
                .border(Color.gray)
        }
        .padding()
    }
}
