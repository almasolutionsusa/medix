import SwiftUI
import SwiftData


/// View to add or edit a PatientModel in SwiftData
struct AddPatientView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    /// If set, the view edits this patient instead of creating a new one.
    var patientToEdit: PatientModel? = nil

    @State private var firstName = ""
    @State private var lastName = ""
    @State private var dob = Date()
    @State private var gender = "Male"
    @State private var mrn = ""

    private var isEditing: Bool { patientToEdit != nil }

    private let genders = ["Male", "Female", "Other"]

    var body: some View {
        Form {
            Section("Personal Info") {
                TextField("First Name", text: $firstName)
                TextField("Last Name", text: $lastName)
                DatePicker("Date of Birth", selection: $dob, displayedComponents: .date)
                Picker("Gender", selection: $gender) {
                    ForEach(genders, id: \.self) { Text($0) }
                }
            }

            Section("Medical Details") {
                TextField("MRN Number", text: $mrn)
                    .disabled(isEditing)
            }

            Section {
                Button(isEditing ? "Save Changes" : "Save Patient") {
                    if let patient = patientToEdit {
                        patient.firstName = firstName
                        patient.lastName = lastName
                        patient.dateOfBirth = dob
                        patient.gender = gender
                    } else {
                        let newPatient = PatientModel(
                            firstName: firstName,
                            lastName: lastName,
                            dateOfBirth: dob,
                            gender: gender,
                            mrn: mrn
                        )
                        modelContext.insert(newPatient)
                    }
                    dismiss()
                }
                .disabled(firstName.isEmpty || lastName.isEmpty || mrn.isEmpty)
            }
        }
        .navigationTitle(isEditing ? "Edit Patient" : "Add Patient")
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") { dismiss() }
            }
        }
        .onAppear {
            if let patient = patientToEdit {
                firstName = patient.firstName
                lastName = patient.lastName
                dob = patient.dateOfBirth
                gender = patient.gender
                mrn = patient.mrn
            }
        }
    }
}
