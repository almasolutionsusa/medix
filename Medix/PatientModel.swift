import SwiftUI
import SwiftData

// SwiftData model for storing patients
@Model
final class PatientModel: Identifiable {
    var id: UUID
    var firstName: String
    var lastName: String
    var dateOfBirth: Date
    var gender: String
    var mrn: String

    init(
        id: UUID = UUID(),
        firstName: String,
        lastName: String,
        dateOfBirth: Date,
        gender: String,
        mrn: String
    ) {
        self.id = id
        self.firstName = firstName
        self.lastName = lastName
        self.dateOfBirth = dateOfBirth
        self.gender = gender
        self.mrn = mrn
    }
}
