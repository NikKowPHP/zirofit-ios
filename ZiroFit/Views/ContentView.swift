import SwiftUI
import WatermelonDB

struct ContentView: View {
    @EnvironmentObject var appState: AppState
    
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
        .onAppear {
            // Check authentication status
            checkAuthStatus()
        }
    }
    
    private func checkAuthStatus() {
        // TODO: Implement actual auth check
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
            withAnimation {
                appState.isLoading = false
                appState.isAuthenticated = false // Change to true if implementing auto-login
            }
        }
    }
}

struct MainTabView: View {
    var body: some View {
        TabView {
            Text("Dashboard")
                .tabItem {
                    Label("Dashboard", systemImage: "house.fill")
                }
            
            Text("Clients")
                .tabItem {
                    Label("Clients", systemImage: "person.2.fill")
                }
            
            Text("Workouts")
                .tabItem {
                    Label("Workouts", systemImage: "dumbbell.fill")
                }
            
            Text("Profile")
                .tabItem {
                    Label("Profile", systemImage: "person.circle.fill")
                }
        }
    }
}

struct LoginView: View {
    @State private var email = ""
    @State private var password = ""
    @State private var isSignUp = false
    @State private var errorMessage: String?
    @EnvironmentObject var appState: AppState
    
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "dumbbell.fill")
                .font(.system(size: 60))
                .foregroundColor(.blue)
            
            Text("ZiroFit")
                .font(.largeTitle)
                .fontWeight(.bold)
            
            VStack(spacing: 15) {
                TextField("Email", text: $email)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .textContentType(.emailAddress)
                    .keyboardType(.emailAddress)
                    .autocapitalization(.none)
                    .disableAutocorrection(true)
                
                SecureField("Password", text: $password)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .textContentType(.password)
                
                if let error = errorMessage {
                    Text(error)
                        .foregroundColor(.red)
                        .font(.caption)
                }
                
                Button(action: isSignUp ? signUp : signIn) {
                    Text(isSignUp ? "Sign Up" : "Sign In")
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.blue)
                        .foregroundColor(.white)
                        .cornerRadius(10)
                }
                
                Button(action: { isSignUp.toggle() }) {
                    Text(isSignUp ? "Already have an account? Sign In" : "Don't have an account? Sign Up")
                        .foregroundColor(.blue)
                        .font(.caption)
                }
            }
            .padding()
        }
        .padding()
    }
    
    private func signIn() {
        // TODO: Implement actual sign in with Supabase
        withAnimation {
            appState.isAuthenticated = true
        }
    }
    
    private func signUp() {
        // TODO: Implement actual sign up with Supabase
        withAnimation {
            appState.isAuthenticated = true
        }
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
            .environmentObject(AppState())
    }
}
