import Foundation
import Combine

@MainActor
final class LoginViewModel: ObservableObject {
    enum Mode: String {
        case signIn
        case signUp
    }
    
    @Published var email = ""
    @Published var password = ""
    @Published var firstName = ""
    @Published var lastName = ""
    @Published var mode: Mode = .signIn
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var didSubmit = false
    
    var isFormValid: Bool {
        guard !email.trimmingCharacters(in: .whitespaces).isEmpty,
              !password.isEmpty else {
            return false
        }
        
        if mode == .signUp {
            return !firstName.isEmpty && !lastName.isEmpty && password.count >= 6
        }
        
        return true
    }
    
    func submit(authService: AuthService) async {
        guard isFormValid else { return }
        isLoading = true
        errorMessage = nil
        
        do {
            switch mode {
            case .signIn:
                _ = try await authService.signIn(email: email, password: password)
            case .signUp:
                let userData: [String: Any] = [
                    "first_name": firstName,
                    "last_name": lastName,
                    "role": "TRAINER"
                ]
                _ = try await authService.signUp(email: email, password: password, userData: userData)
            }
            didSubmit = true
        } catch {
            errorMessage = error.localizedDescription
        }
        
        isLoading = false
    }
    
    func toggleMode() {
        withAnimation(.spring()) {
            mode = mode == .signIn ? .signUp : .signIn
            errorMessage = nil
        }
    }
}

