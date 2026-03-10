import SwiftUI

struct LoginView: View {
    @EnvironmentObject private var authManager: AuthManager
    @EnvironmentObject private var theme: ThemeManager
    @State private var username = ""
    @State private var password = ""
    @State private var showSignUp = false
    @State private var useCodeLogin = false
    @State private var pinCode = ""
    @State private var navigationPath = NavigationPath()

    var body: some View {
        NavigationStack(path: $navigationPath) {
        GeometryReader { geometry in
            let isLandscape = geometry.size.width > geometry.size.height
            let formWidth: CGFloat = geometry.size.width * 0.85
            let inputHeight: CGFloat = isLandscape ? 50 : 58

            ZStack(alignment: .topTrailing) {
                theme.background.ignoresSafeArea()

                // Install UUID
                Text(authManager.installUUID)
                    .font(.system(size: 9, design: .monospaced))
                    .foregroundColor(theme.captionText)
                    .padding(8)

                ScrollView {
                    VStack(spacing: 0) {
                        Spacer()
                            .frame(height: isLandscape ? 30 : geometry.size.height * 0.08)

                        // Logo / App title
                        VStack(spacing: 8) {
                            Image(systemName: "waveform.path.ecg")
                                .font(.system(size: isLandscape ? 40 : 56))
                                .foregroundColor(theme.accent)

                            Text("Medix")
                                .font(.largeTitle)
                                .fontWeight(.bold)
                                .foregroundColor(theme.primaryText)

                            Text("ECG Management System")
                                .font(.subheadline)
                                .foregroundColor(theme.secondaryText)
                        }
                        .padding(.bottom, isLandscape ? 20 : 32)

                        // Login mode toggle
                        HStack(spacing: 0) {
                            Button {
                                withAnimation(.easeInOut(duration: 0.2)) {
                                    useCodeLogin = false
                                    authManager.errorMessage = nil
                                }
                            } label: {
                                Text("Username")
                                    .font(.subheadline)
                                    .fontWeight(.semibold)
                                    .foregroundColor(!useCodeLogin ? theme.textOnAccent : theme.secondaryText)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 40)
                                    .background(
                                        RoundedRectangle(cornerRadius: 10)
                                            .fill(!useCodeLogin ? theme.accent : Color.clear)
                                    )
                            }
                            .buttonStyle(.plain)

                            Button {
                                withAnimation(.easeInOut(duration: 0.2)) {
                                    useCodeLogin = true
                                    authManager.errorMessage = nil
                                }
                            } label: {
                                Text("Code")
                                    .font(.subheadline)
                                    .fontWeight(.semibold)
                                    .foregroundColor(useCodeLogin ? theme.textOnAccent : theme.secondaryText)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 40)
                                    .background(
                                        RoundedRectangle(cornerRadius: 10)
                                            .fill(useCodeLogin ? theme.accent : Color.clear)
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                        .background(
                            RoundedRectangle(cornerRadius: 10)
                                .fill(theme.surface)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 10)
                                .stroke(theme.secondaryText.opacity(0.3), lineWidth: 1)
                        )
                        .frame(width: min(formWidth, isLandscape ? 280 : 360))
                        .padding(.bottom, 24)

                        if useCodeLogin {
                            // PIN code login
                            codeLoginView(formWidth: formWidth, isLandscape: isLandscape, inputHeight: inputHeight)
                        } else {
                            // Username/password login
                            usernameLoginView(formWidth: formWidth, inputHeight: inputHeight)
                        }

                        Spacer()
                            .frame(height: 40)
                    }
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: geometry.size.height)
                }
            }
        }
        .navigationDestination(for: String.self) { route in
            if route == "signup" {
                SignUpView()
            }
        }
        }
    }

    // MARK: - Username / Password Login

    @ViewBuilder
    private func usernameLoginView(formWidth: CGFloat, inputHeight: CGFloat) -> some View {
        VStack(spacing: 16) {
            // Username
            VStack(alignment: .leading, spacing: 6) {
                Text("Username")
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundColor(theme.secondaryText)

                HStack {
                    Image(systemName: "person.fill")
                        .foregroundColor(theme.secondaryText)
                        .frame(width: 20)
                    TextField("Enter username", text: $username)
                        .textContentType(.username)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                        .foregroundColor(theme.primaryText)
                }
                .padding(.horizontal, 14)
                .frame(minHeight: inputHeight)
                .background(
                    RoundedRectangle(cornerRadius: 10)
                        .fill(theme.surface)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(theme.secondaryText.opacity(0.3), lineWidth: 1)
                )
            }

            // Password
            VStack(alignment: .leading, spacing: 6) {
                Text("Password")
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundColor(theme.secondaryText)

                HStack {
                    Image(systemName: "lock.fill")
                        .foregroundColor(theme.secondaryText)
                        .frame(width: 20)
                    SecureField("Enter password", text: $password)
                        .textContentType(.password)
                        .foregroundColor(theme.primaryText)
                }
                .padding(.horizontal, 14)
                .frame(minHeight: inputHeight)
                .background(
                    RoundedRectangle(cornerRadius: 10)
                        .fill(theme.surface)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(theme.secondaryText.opacity(0.3), lineWidth: 1)
                )
            }

            // Error message
            if let error = authManager.errorMessage {
                HStack {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.caption)
                    Text(error)
                        .font(.caption)
                }
                .foregroundColor(theme.statusError)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 4)
            }

            // Sign In button
            Button {
                authManager.login(username: username, password: password)
            } label: {
                HStack(spacing: 8) {
                    Text("Sign In")
                        .fontWeight(.bold)
                }
                .foregroundColor(theme.textOnAccent)
                .frame(maxWidth: .infinity)
                .frame(minHeight: inputHeight)
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(canSignIn ? theme.accent : theme.secondaryText)
                )
            }
            .buttonStyle(.plain)
            .disabled(!canSignIn)

            // Sign Up link
            HStack(spacing: 4) {
                Text("Don't have an account?")
                    .font(.caption)
                    .foregroundColor(theme.secondaryText)
                Button("Sign Up") {
                    navigationPath.append("signup")
                }
                .font(.caption)
                .fontWeight(.bold)
                .foregroundColor(theme.accent)
                .buttonStyle(.plain)
            }
            .padding(.top, 4)
        }
        .frame(width: formWidth)
    }

    // MARK: - Code Login

    @ViewBuilder
    private func codeLoginView(formWidth: CGFloat, isLandscape: Bool, inputHeight: CGFloat) -> some View {
        let padWidth: CGFloat = isLandscape ? min(formWidth, 320) : formWidth
        let buttonHeight: CGFloat = isLandscape ? 64 : 74
        let dotSize: CGFloat = isLandscape ? 18 : 24

        VStack(spacing: isLandscape ? 24 : 28) {
            Text("Enter 6-digit code")
                .font(isLandscape ? .headline : .title3)
                .foregroundColor(theme.primaryText)

            // PIN dots
            HStack(spacing: isLandscape ? 14 : 20) {
                ForEach(0..<6, id: \.self) { index in
                    Circle()
                        .fill(index < pinCode.count ? theme.accent : theme.surface)
                        .frame(width: dotSize, height: dotSize)
                        .overlay(
                            Circle()
                                .stroke(index < pinCode.count ? theme.accent : theme.secondaryText.opacity(0.5), lineWidth: 1.5)
                        )
                }
            }
            .padding(.bottom, 4)

            // Error message
            if let error = authManager.errorMessage {
                HStack {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.caption)
                    Text(error)
                        .font(.caption)
                }
                .foregroundColor(theme.statusError)
            }

            // Number pad
            let columns = [
                GridItem(.flexible()),
                GridItem(.flexible()),
                GridItem(.flexible())
            ]

            LazyVGrid(columns: columns, spacing: isLandscape ? 14 : 16) {
                ForEach(1...9, id: \.self) { number in
                    numberButton(String(number), height: buttonHeight, isLandscape: isLandscape)
                }
                // Bottom row: empty, 0, delete
                Color.clear
                    .frame(height: buttonHeight)
                numberButton("0", height: buttonHeight, isLandscape: isLandscape)
                deleteButton(height: buttonHeight, isLandscape: isLandscape)
            }
            .frame(width: padWidth)
        }
        .frame(width: formWidth)
    }

    @ViewBuilder
    private func numberButton(_ digit: String, height: CGFloat, isLandscape: Bool) -> some View {
        Button {
            guard pinCode.count < 6 else { return }
            pinCode.append(digit)
            authManager.errorMessage = nil
            if pinCode.count == 6 {
                authManager.loginWithCode(pinCode)
                if !authManager.isAuthenticated {
                    // Clear after a short delay so user sees the dots fill
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                        pinCode = ""
                    }
                }
            }
        } label: {
            Text(digit)
                .font(isLandscape ? .title : .title.weight(.medium))
                .fontWeight(.medium)
                .foregroundColor(theme.primaryText)
                .frame(maxWidth: .infinity)
                .frame(height: height)
                .background(
                    RoundedRectangle(cornerRadius: 14)
                        .fill(theme.surface)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(theme.secondaryText.opacity(0.2), lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func deleteButton(height: CGFloat, isLandscape: Bool) -> some View {
        Button {
            guard !pinCode.isEmpty else { return }
            pinCode.removeLast()
            authManager.errorMessage = nil
        } label: {
            Image(systemName: "delete.backward.fill")
                .font(isLandscape ? .title2 : .title)
                .foregroundColor(theme.secondaryText)
                .frame(maxWidth: .infinity)
                .frame(height: height)
                .background(
                    RoundedRectangle(cornerRadius: 14)
                        .fill(theme.surface.opacity(0.5))
                )
        }
        .buttonStyle(.plain)
    }

    private var canSignIn: Bool {
        !username.isEmpty && !password.isEmpty
    }
}
