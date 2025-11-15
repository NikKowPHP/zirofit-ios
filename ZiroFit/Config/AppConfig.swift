import Foundation

enum AppConfig {
    private static let infoDictionary: [String: Any] = {
        guard let dict = Bundle.main.infoDictionary else {
            fatalError("Info.plist file not found")
        }
        return dict
    }()
    
    static let supabaseUrl: String = {
        guard let url = infoDictionary["SUPABASE_URL"] as? String else {
            fatalError("SUPABASE_URL not set in Info.plist")
        }
        return url
    }()
    
    static let supabaseAnonKey: String = {
        guard let key = infoDictionary["SUPABASE_ANON_KEY"] as? String else {
            fatalError("SUPABASE_ANON_KEY not set in Info.plist")
        }
        return key
    }()
    
    static let supabaseJWTSecret: String = {
        guard let secret = infoDictionary["SUPABASE_JWT_SECRET"] as? String else {
            fatalError("SUPABASE_JWT_SECRET not set in Info.plist")
        }
        return secret
    }()
    
    static let backendApiUrl: String = {
        // If BACKEND_API_URL is set, use it; otherwise default to Supabase URL
        if let url = infoDictionary["BACKEND_API_URL"] as? String, !url.isEmpty {
            return url
        }
        // Default to Supabase URL if no separate backend API URL is configured
        return supabaseUrl
    }()
}
