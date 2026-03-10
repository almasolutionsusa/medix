import SwiftUI
import PhotosUI

struct SignUpView: View {
    @EnvironmentObject private var authManager: AuthManager
    @EnvironmentObject private var theme: ThemeManager
    @Environment(\.dismiss) private var dismiss

    @State private var firstName = ""
    @State private var lastName = ""
    @State private var titleField = ""
    @State private var degree = ""
    @State private var selectedRole = ""
    @State private var selectedDepartment = ""
    @State private var email = ""
    @State private var confirmEmail = ""
    @State private var password = ""
    @State private var confirmPassword = ""
    @State private var errorMessage: String?
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var profileImage: Image?
    @State private var profileImageData: Data?

    private let roles = [
        "Cardiologist",
        "Electrophysiologist",
        "Internist",
        "Emergency Physician",
        "General Practitioner",
        "Nurse Practitioner",
        "Physician Assistant",
        "ECG Technician",
        "Registered Nurse",
        "Medical Assistant",
        "Other"
    ]

    private let departments = [
        "Cardiology",
        "Electrophysiology",
        "Emergency Medicine",
        "Internal Medicine",
        "Critical Care / ICU",
        "Surgery",
        "Primary Care",
        "Pediatrics",
        "Radiology",
        "Other"
    ]

    var body: some View {
        GeometryReader { geometry in
            let isLandscape = geometry.size.width > geometry.size.height
            let formWidth: CGFloat = geometry.size.width * 0.85
            let inputHeight: CGFloat = isLandscape ? 50 : 58

            ZStack {
                theme.background.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 0) {
                        Spacer()
                            .frame(height: isLandscape ? 16 : 30)

                        // Profile photo picker
                        PhotosPicker(selection: $selectedPhoto, matching: .images) {
                            ZStack {
                                if let profileImage {
                                    profileImage
                                        .resizable()
                                        .scaledToFill()
                                        .frame(width: 90, height: 90)
                                        .clipShape(Circle())
                                } else {
                                    Circle()
                                        .fill(theme.surface)
                                        .frame(width: 90, height: 90)
                                        .overlay(
                                            Image(systemName: "person.crop.circle.badge.plus")
                                                .font(.system(size: 32))
                                                .foregroundColor(theme.secondaryText)
                                        )
                                }

                                Circle()
                                    .stroke(theme.accent, lineWidth: 2)
                                    .frame(width: 92, height: 92)
                            }
                        }
                        .onChange(of: selectedPhoto) { _, newItem in
                            Task {
                                if let data = try? await newItem?.loadTransferable(type: Data.self) {
                                    profileImageData = data
                                    if let uiImage = UIImage(data: data) {
                                        profileImage = Image(uiImage: uiImage)
                                    }
                                }
                            }
                        }
                        .padding(.bottom, 16)

                        Text("Create Account")
                            .font(.title2)
                            .fontWeight(.bold)
                            .foregroundColor(theme.primaryText)
                            .padding(.bottom, 20)

                        // Form
                        VStack(spacing: 14) {
                            // Name row
                            HStack(spacing: 12) {
                                formField(icon: "person.fill", placeholder: "First Name", text: $firstName, height: inputHeight)
                                formField(icon: "person.fill", placeholder: "Last Name", text: $lastName, height: inputHeight)
                            }

                            // Title & Degree row (optional)
                            HStack(spacing: 12) {
                                formField(icon: "textformat", placeholder: "Title (optional)", text: $titleField, height: inputHeight)
                                formField(icon: "graduationcap.fill", placeholder: "Degree (optional)", text: $degree, height: inputHeight)
                            }

                            // Role picker
                            pickerField(icon: "stethoscope", label: "Role", selection: $selectedRole, options: roles, height: inputHeight)

                            // Department picker
                            pickerField(icon: "building.2.fill", label: "Department", selection: $selectedDepartment, options: departments, height: inputHeight)

                            // Email (used as login username)
                            VStack(alignment: .leading, spacing: 4) {
                                formField(icon: "envelope.fill", placeholder: "Email", text: $email, keyboard: .emailAddress, height: inputHeight)
                                Text("Email will be used as your login username")
                                    .font(.caption2)
                                    .foregroundColor(theme.captionText)
                                    .padding(.leading, 4)
                            }

                            // Confirm email
                            formField(icon: "envelope.badge.fill", placeholder: "Confirm Email", text: $confirmEmail, keyboard: .emailAddress, height: inputHeight)

                            if !confirmEmail.isEmpty && email.lowercased() != confirmEmail.lowercased() {
                                HStack {
                                    Image(systemName: "exclamationmark.triangle.fill")
                                        .font(.caption)
                                    Text("Emails do not match")
                                        .font(.caption)
                                }
                                .foregroundColor(theme.statusError)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            }

                            // Password
                            secureField(icon: "lock.fill", placeholder: "Password", text: $password, height: inputHeight)

                            // Confirm password
                            secureField(icon: "lock.rotation", placeholder: "Confirm Password", text: $confirmPassword, height: inputHeight)

                            // Password mismatch warning
                            if !confirmPassword.isEmpty && password != confirmPassword {
                                HStack {
                                    Image(systemName: "exclamationmark.triangle.fill")
                                        .font(.caption)
                                    Text("Passwords do not match")
                                        .font(.caption)
                                }
                                .foregroundColor(theme.statusError)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            }

                            // Error message
                            if let error = errorMessage {
                                HStack {
                                    Image(systemName: "exclamationmark.triangle.fill")
                                        .font(.caption)
                                    Text(error)
                                        .font(.caption)
                                }
                                .foregroundColor(theme.statusError)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            }

                            // Create Account button
                            Button {
                                createAccount()
                            } label: {
                                Text("Create Account")
                                    .fontWeight(.bold)
                                    .foregroundColor(theme.textOnAccent)
                                    .frame(maxWidth: .infinity)
                                    .frame(minHeight: inputHeight)
                                    .background(
                                        RoundedRectangle(cornerRadius: 12)
                                            .fill(canCreate ? theme.accent : theme.secondaryText)
                                    )
                            }
                            .disabled(!canCreate)

                            // Terms and privacy
                            Text("By tapping Create Account, I agree to Medix Terms and Privacy Policy")
                                .font(.caption2)
                                .foregroundColor(theme.captionText)
                                .multilineTextAlignment(.center)
                                .padding(.top, 2)
                        }
                        .frame(width: formWidth)

                        Spacer()
                            .frame(height: 40)
                    }
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: geometry.size.height)
                }
            }
        }
        .navigationTitle("Sign Up")
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: - Helpers

    private var canCreate: Bool {
        !firstName.isEmpty &&
        !lastName.isEmpty &&
        !email.isEmpty &&
        email.lowercased() == confirmEmail.lowercased() &&
        !password.isEmpty &&
        password == confirmPassword
    }

    private func createAccount() {
        errorMessage = nil

        // Compress profile image
        var imageData: Data?
        if let profileImageData,
           let uiImage = UIImage(data: profileImageData) {
            imageData = uiImage.jpegData(compressionQuality: 0.5)
        }

        let user = RegisteredUser(
            firstName: firstName,
            lastName: lastName,
            title: titleField,
            degree: degree,
            role: selectedRole,
            department: selectedDepartment,
            email: email,
            password: password,
            profileImageData: imageData
        )

        if let error = authManager.register(user: user) {
            errorMessage = error
        } else {
            dismiss()
        }
    }

    // MARK: - Reusable field builders

    private func formField(icon: String, placeholder: String, text: Binding<String>, keyboard: UIKeyboardType = .default, height: CGFloat = 50) -> some View {
        HStack {
            Image(systemName: icon)
                .foregroundColor(theme.secondaryText)
                .frame(width: 20)
            TextField(placeholder, text: text)
                .keyboardType(keyboard)
                .autocapitalization(keyboard == .emailAddress ? .none : .words)
                .disableAutocorrection(true)
                .foregroundColor(theme.primaryText)
        }
        .padding(.horizontal, 14)
        .frame(minHeight: height)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(theme.surface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(theme.secondaryText.opacity(0.3), lineWidth: 1)
        )
    }

    private func secureField(icon: String, placeholder: String, text: Binding<String>, height: CGFloat = 50) -> some View {
        HStack {
            Image(systemName: icon)
                .foregroundColor(theme.secondaryText)
                .frame(width: 20)
            SecureField(placeholder, text: text)
                .foregroundColor(theme.primaryText)
        }
        .padding(.horizontal, 14)
        .frame(minHeight: height)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(theme.surface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(theme.secondaryText.opacity(0.3), lineWidth: 1)
        )
    }

    private func pickerField(icon: String, label: String, selection: Binding<String>, options: [String], height: CGFloat = 50) -> some View {
        HStack {
            Image(systemName: icon)
                .foregroundColor(theme.secondaryText)
                .frame(width: 20)

            Menu {
                Button("None") {
                    selection.wrappedValue = ""
                }
                ForEach(options, id: \.self) { option in
                    Button(option) {
                        selection.wrappedValue = option
                    }
                }
            } label: {
                HStack {
                    Text(selection.wrappedValue.isEmpty ? label : selection.wrappedValue)
                        .foregroundColor(selection.wrappedValue.isEmpty ? theme.secondaryText : theme.primaryText)
                    Spacer()
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.caption)
                        .foregroundColor(theme.secondaryText)
                }
            }
        }
        .padding(.horizontal, 14)
        .frame(minHeight: height)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(theme.surface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(theme.secondaryText.opacity(0.3), lineWidth: 1)
        )
    }
}
