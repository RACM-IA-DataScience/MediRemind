import AuthenticationServices
import Foundation
import SwiftUI

/// Perfil del usuario autenticado (Apple, cuenta de prueba o invitado offline).
/// Equivalente a `UserProfile` en `AuthRepository.kt`.
struct UserProfile: Codable, Equatable {
    let id: String
    let displayName: String
    let email: String
    let isGuest: Bool
}

/// Gestor de autenticación y persistencia de sesión en `UserDefaults`.
/// Equivalente a `AuthRepository.kt` + `AuthViewModel.kt`.
@MainActor
final class AuthManager: ObservableObject {
    @Published private(set) var currentUser: UserProfile?
    @Published var errorMessage: String?

    private let storageKey = "mediremind_current_user"

    init() {
        self.currentUser = loadSavedUser()
    }

    var currentUserId: String {
        currentUser?.id ?? "guest_local"
    }

    private func loadSavedUser() -> UserProfile? {
        guard let data = UserDefaults.standard.data(forKey: storageKey) else { return nil }
        return try? JSONDecoder().decode(UserProfile.self, from: data)
    }

    private func persistUser(_ user: UserProfile) {
        if let data = try? JSONEncoder().encode(user) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
        currentUser = user
        errorMessage = nil
    }

    /// Procesa el resultado nativo de **Sign in with Apple** (`AuthenticationServices`).
    func handleAppleSignIn(result: Result<ASAuthorization, Error>) {
        switch result {
        case .success(let authorization):
            guard let credential = authorization.credential as? ASAuthorizationAppleIDCredential else {
                errorMessage = "Credencial de Apple no reconocida."
                return
            }

            let fullName = [credential.fullName?.givenName, credential.fullName?.familyName]
                .compactMap { $0 }
                .joined(separator: " ")
                .trimmingCharacters(in: .whitespaces)

            let userId = "apple_user_\(credential.user)"
            let displayName = fullName.isEmpty ? "Usuario Apple" : fullName
            let email = credential.email ?? "privado@privaterelay.appleid.com"

            persistUser(UserProfile(id: userId, displayName: displayName, email: email, isGuest: false))

        case .failure(let error):
            let nsError = error as NSError
            if nsError.code != ASAuthorizationError.canceled.rawValue {
                errorMessage = "No se pudo iniciar sesión con Apple: \(error.localizedDescription)"
            }
        }
    }

    /// Inicia sesión en modo invitado local (100% offline).
    func signInAsGuest(customName: String = "Paciente Invitado") {
        let guest = UserProfile(
            id: "guest_local",
            displayName: customName,
            email: "modo.local@mediremind.app",
            isGuest: true
        )
        persistUser(guest)
    }

    /// Inicia sesión con una cuenta de ejemplo (útil en el Simulador de Xcode).
    func signInMockAccount(name: String, email: String) {
        let cleanEmail = email
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
            .replacingOccurrences(of: "@", with: "_")
            .replacingOccurrences(of: ".", with: "_")

        let mock = UserProfile(
            id: "user_\(cleanEmail)",
            displayName: name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Usuario" : name.trimmingCharacters(in: .whitespacesAndNewlines),
            email: email.trimmingCharacters(in: .whitespacesAndNewlines),
            isGuest: false
        )
        persistUser(mock)
    }

    func signOut() {
        UserDefaults.standard.removeObject(forKey: storageKey)
        currentUser = nil
    }
}
