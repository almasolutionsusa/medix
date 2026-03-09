//
//  PatientsListView.swift
//  Medix
//
//  Created by Nadir Zohar on 4/22/25.
//
import SwiftUI
import SwiftData

struct PatientsListView: View {
    @EnvironmentObject private var theme: ThemeManager
    @EnvironmentObject private var bt: BluetoothManager
    @Query(sort: \PatientModel.lastName, order: .forward)
    private var patients: [PatientModel]

    @Query(sort: \ECGRecording.recordingDate, order: .reverse)
    private var allRecordings: [ECGRecording]

    @State private var showAddPatient = false
    @State private var patientToEdit: PatientModel?
    @State private var patientForTests: PatientModel?
    @State private var patientForEKG: PatientModel?

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            List {
                ForEach(patients) { patient in
                    HStack {
                        // Patient info – single line keeps text vertically centred
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(patient.firstName) \(patient.lastName)")
                                .font(.headline)
                            Text("DOB: \(patient.dateOfBirth, style: .date)  |  \(patient.gender)  |  MRN: \(patient.mrn)")
                                .font(.subheadline)
                                .foregroundColor(theme.secondaryText)
                        }

                        Spacer(minLength: 16)

                        // Action buttons – right-aligned, no chevron
                        HStack(spacing: 10) {
                            Button {
                                patientToEdit = patient
                            } label: {
                                Image(systemName: "pencil")
                                    .font(.title2)
                                    .foregroundColor(theme.textOnAccent)
                                    .frame(width: 56, height: 56)
                                    .background(
                                        RoundedRectangle(cornerRadius: 12)
                                            .fill(theme.tileColor1)
                                    )
                            }
                            .buttonStyle(.borderless)

                            Button {
                                patientForTests = patient
                            } label: {
                                Image(systemName: "list.clipboard")
                                    .font(.title2)
                                    .foregroundColor(theme.textOnAccent)
                                    .frame(width: 56, height: 56)
                                    .background(
                                        RoundedRectangle(cornerRadius: 12)
                                            .fill(theme.tileColor2)
                                    )
                            }
                            .buttonStyle(.borderless)

                            Button {
                                patientForEKG = patient
                            } label: {
                                Image(systemName: "waveform.path.ecg")
                                    .font(.title2)
                                    .foregroundColor(theme.textOnAccent)
                                    .frame(width: 56, height: 56)
                                    .background(
                                        RoundedRectangle(cornerRadius: 12)
                                            .fill(theme.tileColor3)
                                    )
                            }
                            .buttonStyle(.borderless)
                        }
                    }
                    .padding(.vertical, 6)
                }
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
        .navigationTitle("All Patients")
        .navigationDestination(item: $patientForEKG) { patient in
            EKGView(initialPatient: patient)
        }
        .sheet(isPresented: $showAddPatient) {
            NavigationStack {
                AddPatientView()
            }
        }
        .sheet(item: $patientToEdit) { patient in
            NavigationStack {
                AddPatientView(patientToEdit: patient)
            }
        }
        .sheet(item: $patientForTests) { patient in
            NavigationStack {
                PatientRecordingsView(patient: patient)
                    .environmentObject(theme)
            }
        }
    }
}

// MARK: - Patient Recordings View

struct PatientRecordingsView: View {
    let patient: PatientModel
    @EnvironmentObject private var theme: ThemeManager
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \ECGRecording.recordingDate, order: .reverse)
    private var allRecordings: [ECGRecording]

    private var patientRecordings: [ECGRecording] {
        allRecordings.filter { $0.patientMRN == patient.mrn }
    }

    @State private var selectedRecording: ECGRecording?

    var body: some View {
        Group {
            if patientRecordings.isEmpty {
                ContentUnavailableView {
                    Label("No Recordings", systemImage: "waveform.path.ecg")
                } description: {
                    Text("No ECG recordings found for this patient.")
                }
            } else {
                List {
                    ForEach(patientRecordings) { recording in
                        Button {
                            selectedRecording = recording
                        } label: {
                            RecordingRow(recording: recording)
                        }
                    }
                }
            }
        }
        .navigationTitle("\(patient.firstName) \(patient.lastName)")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Done") { dismiss() }
            }
        }
        .fullScreenCover(item: $selectedRecording) { recording in
            PDFPreviewView(recording: recording)
        }
    }
}
