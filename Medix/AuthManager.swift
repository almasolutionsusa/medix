import Foundation
import Security

struct RegisteredUser: Codable {
    let firstName: String
    let lastName: String
    let title: String
    let degree: String
    let role: String
    let department: String
    let email: String
    let password: String
    var profileImageData: Data?

    /// Email is used as the login username
    var username: String { email }
}

class AuthManager: ObservableObject {
    @Published var isAuthenticated = false
    @Published var isLoading = false
    @Published var errorMessage: String?

    private static let keychainService = "com.medix.authToken"
    private static let keychainAccount = "authToken"
    private static let environmentKey = "selectedEnvironment"
    private static let loginEnabledKey = "loginEnabled"
    private static let installUUIDKey = "installUUID"

    /// Unique device/install identifier, generated once on first launch.
    var installUUID: String {
        if let existing = UserDefaults.standard.string(forKey: Self.installUUIDKey) {
            return existing
        }
        let newUUID = UUID().uuidString
        UserDefaults.standard.set(newUUID, forKey: Self.installUUIDKey)
        return newUUID
    }

    /// Whether login is required. When disabled, the app skips the login screen.
    var loginEnabled: Bool {
        get { UserDefaults.standard.object(forKey: Self.loginEnabledKey) as? Bool ?? false }
        set {
            UserDefaults.standard.set(newValue, forKey: Self.loginEnabledKey)
            if !newValue {
                // Bypass login immediately when disabled
                isAuthenticated = true
            }
            objectWillChange.send()
        }
    }

    var currentEnvironment: AppEnvironment {
        get {
            let stored = UserDefaults.standard.string(forKey: Self.environmentKey) ?? ""
            return AppEnvironment(rawValue: stored) ?? .development
        }
        set {
            UserDefaults.standard.set(newValue.rawValue, forKey: Self.environmentKey)
            objectWillChange.send()
        }
    }

    // MARK: - Public API

    /// Check for existing session on app launch
    func checkExistingSession() {
        if !loginEnabled {
            isAuthenticated = true
            return
        }
        isAuthenticated = getToken() != nil
    }

    // Hardcoded credentials
    private static let validUsername = "admin"
    private static let validPassword = "admin"
    private static let validPinCode = "000000"
    private static let registeredUsersKey = "registeredUsers"

    /// Authenticate with username and password
    func login(username: String, password: String) {
        guard !username.isEmpty, !password.isEmpty else {
            errorMessage = "Please enter both username and password."
            return
        }

        errorMessage = nil

        // Check hardcoded admin
        if username == Self.validUsername && password == Self.validPassword {
            saveToken("authenticated")
            isAuthenticated = true
            return
        }

        // Check registered users (email is the username)
        let users = getRegisteredUsers()
        if let user = users.first(where: { $0.email.lowercased() == username.lowercased() && $0.password == password }) {
            saveToken("user_\(user.username)")
            isAuthenticated = true
            return
        }

        errorMessage = "Invalid username or password."
    }

    /// Authenticate with a 6-digit PIN code
    func loginWithCode(_ code: String) {
        guard code.count == 6 else { return }

        errorMessage = nil

        if code == Self.validPinCode {
            saveToken("authenticated_pin")
            isAuthenticated = true
            return
        }

        errorMessage = "Invalid code."
    }

    // MARK: - Registration

    /// Register a new user. Returns nil on success, or an error message.
    func register(user: RegisteredUser) -> String? {
        var users = getRegisteredUsers()

        if users.contains(where: { $0.email.lowercased() == user.email.lowercased() }) {
            return "Email already registered."
        }

        users.append(user)
        saveRegisteredUsers(users)
        return nil
    }

    func getRegisteredUsers() -> [RegisteredUser] {
        guard let data = UserDefaults.standard.data(forKey: Self.registeredUsersKey),
              let users = try? JSONDecoder().decode([RegisteredUser].self, from: data) else {
            return []
        }
        return users
    }

    private func saveRegisteredUsers(_ users: [RegisteredUser]) {
        if let data = try? JSONEncoder().encode(users) {
            UserDefaults.standard.set(data, forKey: Self.registeredUsersKey)
        }
    }

    /// Clear session and return to login
    func logout() {
        deleteToken()
        isAuthenticated = false
        errorMessage = nil
    }

    // MARK: - Keychain Helpers

    private func saveToken(_ token: String) {
        deleteToken()

        guard let data = token.data(using: .utf8) else { return }

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: Self.keychainService,
            kSecAttrAccount as String: Self.keychainAccount,
            kSecValueData as String: data
        ]

        SecItemAdd(query as CFDictionary, nil)
    }

    func getToken() -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: Self.keychainService,
            kSecAttrAccount as String: Self.keychainAccount,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]

        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)

        guard status == errSecSuccess,
              let data = result as? Data,
              let token = String(data: data, encoding: .utf8) else {
            return nil
        }

        return token
    }

    private func deleteToken() {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: Self.keychainService,
            kSecAttrAccount as String: Self.keychainAccount
        ]

        SecItemDelete(query as CFDictionary)
    }
}
