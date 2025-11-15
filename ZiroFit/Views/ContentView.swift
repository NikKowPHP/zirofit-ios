import SwiftUI
import WatermelonDB

struct ContentView: View {
    @EnvironmentObject var appState: AppState
    @StateObject private var authService = AuthService.shared
    
    var body: some View {
        Group {
            if appState.isLoading {
                ProgressView("Loading...")
            } else if appState.isAuthenticated {
                MainTabView()
            } else {
                LoginView()
            }
        }
        .environmentObject(authService)
        .onAppear {
            checkAuthStatus()
        }
        .onChange(of: authService.isAuthenticated) { newValue in
            withAnimation {
                appState.isAuthenticated = newValue
            }
        }
    }
    
    private func checkAuthStatus() {
        Task {
            let restored = await authService.restoreSession()
            withAnimation {
                appState.isLoading = false
                appState.isAuthenticated = restored
            }
        }
    }
}

struct MainTabView: View {
    @EnvironmentObject var authService: AuthService
    
    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            TabView {
                DashboardView()
                    .tabItem {
                        Label("Dashboard", systemImage: "house.fill")
                    }
                
                ClientsView()
                    .tabItem {
                        Label("Clients", systemImage: "person.2.fill")
                    }
                
                WorkoutsView()
                    .tabItem {
                        Label("Workouts", systemImage: "dumbbell.fill")
                    }
                
                ProfileView()
                    .tabItem {
                        Label("Profile", systemImage: "person.circle.fill")
                    }
            }
            .environmentObject(authService)
            
            SyncIndicatorView()
                .padding(.trailing, 16)
                .padding(.bottom, 34)
        }
    }
}

struct LoginView: View {
    @StateObject private var viewModel = LoginViewModel()
    @EnvironmentObject var authService: AuthService
    @FocusState private var focusedField: Field?
    
    enum Field {
        case email, firstName, lastName, password
    }
    
    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                VStack(spacing: 12) {
                    Image(systemName: "dumbbell.fill")
                        .font(.system(size: 60))
                        .foregroundColor(.blue)
                    Text("ZiroFit")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                }
                
                VStack(spacing: 16) {
                    TextField("Email", text: $viewModel.email)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                        .textContentType(.emailAddress)
                        .keyboardType(.emailAddress)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                        .disabled(viewModel.isLoading)
                        .focused($focusedField, equals: .email)
                        .submitLabel(.next)
                        .onSubmit {
                            focusNext(from: .email)
                        }
                    
                    if viewModel.mode == .signUp {
                        TextField("First Name", text: $viewModel.firstName)
                            .textFieldStyle(RoundedBorderTextFieldStyle())
                            .textContentType(.givenName)
                            .disabled(viewModel.isLoading)
                            .focused($focusedField, equals: .firstName)
                            .submitLabel(.next)
                            .onSubmit { focusNext(from: .firstName) }
                        
                        TextField("Last Name", text: $viewModel.lastName)
                            .textFieldStyle(RoundedBorderTextFieldStyle())
                            .textContentType(.familyName)
                            .disabled(viewModel.isLoading)
                            .focused($focusedField, equals: .lastName)
                            .submitLabel(.next)
                            .onSubmit { focusNext(from: .lastName) }
                    }
                    
                    SecureField("Password", text: $viewModel.password)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                        .textContentType(viewModel.mode == .signUp ? .newPassword : .password)
                        .disabled(viewModel.isLoading)
                        .focused($focusedField, equals: .password)
                        .submitLabel(.go)
                        .onSubmit { Task { await submit() } }
                    
                    if let error = viewModel.errorMessage {
                        Text(error)
                            .foregroundColor(.red)
                            .font(.caption)
                            .multilineTextAlignment(.center)
                            .transition(.opacity)
                    }
                    
                    Button(action: { Task { await submit() } }) {
                        HStack {
                            if viewModel.isLoading {
                                ProgressView()
                                    .progressViewStyle(CircularProgressViewStyle(tint: .white))
                            } else {
                                Image(systemName: viewModel.mode == .signIn ? "arrow.right.circle.fill" : "person.badge.plus.fill")
                                Text(viewModel.mode == .signIn ? "Sign In" : "Create Account")
                                    .fontWeight(.semibold)
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(viewModel.isFormValid ? Color.blue : Color.gray)
                        .foregroundColor(.white)
                        .cornerRadius(12)
                    }
                    .disabled(!viewModel.isFormValid || viewModel.isLoading)
                    
                    Button(action: {
                        HapticFeedback.light.generate()
                        viewModel.toggleMode()
                        switch viewModel.mode {
                        case .signIn: focusedField = .email
                        case .signUp: focusedField = .firstName
                        }
                    }) {
                        Text(viewModel.mode == .signIn ? "Need an account? Sign Up" : "Already registered? Sign In")
                            .font(.footnote)
                            .foregroundColor(.blue)
                    }
                    .disabled(viewModel.isLoading)
                }
                .padding()
                .background(.thinMaterial)
                .cornerRadius(16)
                .shadow(color: Color.black.opacity(0.1), radius: 10, x: 0, y: 4)
            }
            .padding()
        }
        .alert("Authentication Error", isPresented: .constant(viewModel.errorMessage != nil)) {
            Button("OK", role: .cancel) { viewModel.errorMessage = nil }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
    }
    
    private func submit() async {
        guard !viewModel.isLoading else { return }
        HapticFeedback.light.generate()
        await viewModel.submit(authService: authService)
    }
    
    private func focusNext(from field: Field) {
        switch field {
        case .email:
            focusedField = viewModel.mode == .signIn ? .password : .firstName
        case .firstName:
            focusedField = .lastName
        case .lastName:
            focusedField = .password
        case .password:
            focusedField = nil
        }
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
            .environmentObject(AppState())
    }
}
