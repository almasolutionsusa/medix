//
//  PatientSearchModal.swift
//  Medix
//
//  Created by Nadir Zohar on 4/22/25.
//

//import SwiftUICore
import SwiftUI
import _SwiftData_SwiftUI

// Modal view with a callback for selection
struct PatientSearchModal: View {
    @EnvironmentObject private var theme: ThemeManager
    @State private var searchText = ""
    @State private var showAddPatient = false
    @Environment(\.modelContext) private var modelContext
    @Environment(\.presentationMode) var presentationMode
    
    @Query(sort: \PatientModel.lastName, order: .forward)
    private var patients: [PatientModel]
    
    let onSelect: (PatientModel) -> Void

    var filteredPatients: [PatientModel] {
        if searchText.isEmpty { return patients }
        return patients.filter {
            $0.lastName.localizedCaseInsensitiveContains(searchText) ||
            $0.mrn.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        NavigationView {
            ZStack(alignment: .bottomTrailing) {
                VStack(spacing: 0) {
                    TextField("Search by name or MRN", text: $searchText)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                        .padding(.horizontal)
                        .padding(.vertical, 8)

                    List(filteredPatients, id: \.mrn) { patient in
                        Button(action: {
                            onSelect(patient)
                            presentationMode.wrappedValue.dismiss()
                        }) {
                            VStack(alignment: .leading) {
                                Text("\(patient.lastName), \(patient.firstName)")
                                    .bold()
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.8)
                                Text("MRN: \(patient.mrn)")
                                    .font(.subheadline)
                                    .foregroundColor(theme.secondaryText)
                                    .lineLimit(1)
                            }
                            .padding(.vertical, 4)
                        }
                    }
                    .listStyle(.plain)
                }

                // Floating add-patient button
                Button {
                    showAddPatient = true
                } label: {
                    Image(systemName: "plus")
                        .font(.title2.bold())
                        .foregroundColor(theme.textOnAccent)
                        .frame(width: 56, height: 56)
                        .background(Circle().fill(theme.accent))
                        .shadow(color: theme.background.opacity(0.3), radius: 4, x: 0, y: 2)
                }
                .padding(20)
            }
            .navigationTitle("Patient Search")
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $showAddPatient) {
                NavigationStack {
                    AddPatientView()
                }
            }
        }
        .navigationViewStyle(.stack)
    }
}
