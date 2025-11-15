import Foundation
import WatermelonDB
import Combine
import SwiftUI

struct CalendarItem: Identifiable {
    let id: String
    let title: String
    let startTime: Date
    let endTime: Date
    let type: CalendarItemType
    let associatedId: String
    
    enum CalendarItemType {
        case booking
        case workoutSession
    }
}

@MainActor
final class CalendarViewModel: ObservableObject {
    @Published private(set) var bookings: [Booking] = []
    @Published private(set) var plannedSessions: [WorkoutSession] = []
    @Published private(set) var isLoading = false
    @Published var error: Error?
    @Published var selectedDate: Date = Date()
    
    private var cancellables = Set<AnyCancellable>()
    private var authService: AuthService?
    
    // MARK: - Setup
    
    func setup(authService: AuthService) async {
        self.authService = authService
        
        // Observe auth state changes
        authService.$isAuthenticated
            .sink { [weak self] isAuthenticated in
                if isAuthenticated {
                    Task { [weak self] in
                        await self?.loadData()
                    }
                } else {
                    self?.bookings = []
                    self?.plannedSessions = []
                }
            }
            .store(in: &cancellables)
    }
    
    // MARK: - Data Loading
    
    func loadData() async {
        guard authService?.isAuthenticated == true else { return }
        guard let userId = authService?.currentUser?.id else { return }
        
        do {
            isLoading = true
            
            // Load bookings for the user (as client or trainer)
            let clientBookings = try await Booking.findByClient(userId)
            let trainerBookings = try await Booking.findByTrainer(userId)
            bookings = Array(Set(clientBookings + trainerBookings))
            
            // Load planned workout sessions
            plannedSessions = try await WorkoutSession.findUpcomingSessions(userId: userId)
                .filter { $0.sessionStatus == .planned }
            
            isLoading = false
        } catch {
            self.error = error
            isLoading = false
        }
    }
    
    func loadDataForDate(_ date: Date) async {
        guard authService?.isAuthenticated == true else { return }
        
        do {
            isLoading = true
            
            // Load bookings for the specific date
            bookings = try await Booking.findByDate(date)
            
            // Load planned sessions for the date
            let calendar = Calendar.current
            let startOfDay = calendar.startOfDay(for: date)
            let endOfDay = calendar.date(byAdding: .day, value: 1, to: startOfDay)!
            let startTime = startOfDay.timeIntervalSince1970
            let endTime = endOfDay.timeIntervalSince1970
            
            plannedSessions = try await database.collections.get(table: "workout_sessions")
                .query(where: ["start_time >= ? AND start_time < ? AND status == ?", 
                              startTime, endTime, WorkoutSessionStatus.planned.rawValue])
                .fetchAll()
            
            isLoading = false
        } catch {
            self.error = error
            isLoading = false
        }
    }
    
    // MARK: - Calendar Items
    
    var calendarItems: [CalendarItem] {
        var items: [CalendarItem] = []
        
        // Add bookings
        for booking in bookings {
            items.append(CalendarItem(
                id: booking.id,
                title: booking.title,
                startTime: booking.startDate,
                endTime: booking.endDate,
                type: .booking,
                associatedId: booking.id
            ))
        }
        
        // Add planned workout sessions
        for session in plannedSessions {
            let startDate = Date(timeIntervalSince1970: session.startTime)
            let endDate = session.endTime.map { Date(timeIntervalSince1970: $0) } ?? 
                         Calendar.current.date(byAdding: .hour, value: 1, to: startDate)!
            
            items.append(CalendarItem(
                id: session.id,
                title: session.workoutTemplate?.name ?? "Workout Session",
                startTime: startDate,
                endTime: endDate,
                type: .workoutSession,
                associatedId: session.id
            ))
        }
        
        return items.sorted { $0.startTime < $1.startTime }
    }
    
    func itemsForDate(_ date: Date) -> [CalendarItem] {
        let calendar = Calendar.current
        return calendarItems.filter { item in
            calendar.isDate(item.startTime, inSameDayAs: date)
        }
    }
    
    // MARK: - Actions
    
    func refresh() async {
        // First try to sync with the server
        await SyncService.shared.sync()
        
        // Then refresh the local data
        await loadData()
    }
    
    func createBooking(
        clientId: String,
        trainerId: String,
        title: String,
        description: String? = nil,
        startTime: Date,
        endTime: Date,
        location: String? = nil,
        notes: String? = nil
    ) async throws -> Booking {
        let booking = try await Booking.create(
            clientId: clientId,
            trainerId: trainerId,
            title: title,
            description: description,
            startTime: startTime.timeIntervalSince1970,
            endTime: endTime.timeIntervalSince1970,
            location: location,
            notes: notes
        )
        
        // Refresh data
        await loadData()
        
        return booking
    }
    
    func createPlannedSession(
        clientId: String,
        trainerId: String,
        workoutTemplateId: String? = nil,
        startTime: Date,
        notes: String? = nil
    ) async throws -> WorkoutSession {
        let session = try await WorkoutSession.create(
            clientId: clientId,
            trainerId: trainerId,
            workoutTemplateId: workoutTemplateId,
            status: .planned,
            startTime: startTime.timeIntervalSince1970,
            notes: notes
        )
        
        // Refresh data
        await loadData()
        
        return session
    }
}

// MARK: - Preview Helpers

extension CalendarViewModel {
    static func previewWithItems(_ items: [CalendarItem] = []) -> CalendarViewModel {
        let viewModel = CalendarViewModel()
        // Preview data would be set here
        return viewModel
    }
}

