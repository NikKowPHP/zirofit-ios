import Foundation
import WatermelonDB

@MainActor
final class DashboardViewModel: ObservableObject {
    @Published private(set) var activeClientCount: Int = 0
    @Published private(set) var sessionsThisWeek: Int = 0
    @Published private(set) var completedSessions: Int = 0
    @Published private(set) var recentSessions: [WorkoutSession] = []
    @Published private(set) var isLoading = false
    @Published var error: Error?
    
    func load(authService: AuthService) async {
        guard let trainerId = authService.currentUser?.id else { return }
        isLoading = true
        defer { isLoading = false }
        
        do {
            let clients = try await Client.findByTrainer(trainerId)
            activeClientCount = clients.filter(\.isActive).count
            
            let sessions = try await WorkoutSession.findByTrainer(trainerId)
            let now = Date()
            let calendar = Calendar.current
            let startOfWeek = calendar.date(from: calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: now)) ?? now
            let endOfWeek = calendar.date(byAdding: .day, value: 7, to: startOfWeek) ?? now
            let startInterval = startOfWeek.timeIntervalSince1970
            let endInterval = endOfWeek.timeIntervalSince1970
            
            sessionsThisWeek = sessions.filter { $0.startTime >= startInterval && $0.startTime < endInterval }.count
            completedSessions = sessions.filter { $0.sessionStatus == .completed }.count
            recentSessions = Array(sessions.sorted { $0.startTime > $1.startTime }.prefix(3))
        } catch {
            self.error = error
        }
    }
}

