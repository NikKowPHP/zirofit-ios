import Foundation
import WatermelonDB
import Combine

@MainActor
final class WorkoutSessionViewModel: ObservableObject {
    @Published var session: WorkoutSession
    @Published var exerciseLogs: [ClientExerciseLog] = []
    @Published var isLoading = false
    @Published var error: Error?
    @Published var isEditing = false
    @Published var showAddExercise = false
    
    // Form state
    @Published var notes: String
    @Published var isCompleted: Bool
    
    private var cancellables = Set<AnyCancellable>()
    private var observationToken: AnyCancellable?
    
    init(session: WorkoutSession) {
        self.session = session
        self.notes = session.notes ?? ""
        self.isCompleted = session.status.lowercased() == "completed"
        
        // Set up observation for session changes
        observeSession()
    }
    
    private func observeSession() {
        observationToken = session.observe()
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    if case .failure(let error) = completion {
                        self?.error = error
                    }
                },
                receiveValue: { [weak self] session in
                    self?.session = session
                    self?.notes = session.notes ?? ""
                    self?.isCompleted = session.status.lowercased() == "completed"
                }
            )
    }
    
    func loadData() async {
        isLoading = true
        
        do {
            // Load exercise logs for this session
            exerciseLogs = try await session.exerciseLogs.fetch()
                .sorted { $0.order < $1.order }
            
            // Load related data for each log
            for log in exerciseLogs {
                _ = try? await log.exercise.fetch()
            }
            
            isLoading = false
        } catch {
            self.error = error
            isLoading = false
        }
    }
    
    func saveChanges() async -> Bool {
        do {
            try await session.update(
                notes: notes.isEmpty ? nil : notes,
                status: isCompleted ? "completed" : "in_progress"
            )
            await SyncService.shared.sync()
            return true
        } catch {
            self.error = error
            return false
        }
    }
    
    func addExerciseLog(_ exercise: Exercise) async -> Bool {
        do {
            let order = (exerciseLogs.map(\.order).max() ?? 0) + 1
            let log = try await ClientExerciseLog.create(
                clientId: session.clientId,
                workoutSessionId: session.id,
                exerciseId: exercise.id,
                order: order
            )
            exerciseLogs.append(log)
            await SyncService.shared.sync()
            return true
        } catch {
            self.error = error
            return false
        }
    }
    
    func deleteExerciseLog(_ log: ClientExerciseLog) async -> Bool {
        do {
            try await log.markAsDeleted()
            exerciseLogs.removeAll { $0.id == log.id }
            await reorderExerciseLogs()
            await SyncService.shared.sync()
            return true
        } catch {
            self.error = error
            return false
        }
    }
    
    private func reorderExerciseLogs() async {
        for (index, log) in exerciseLogs.enumerated() {
            if log.order != index + 1 {
                try? await log.update(order: index + 1)
            }
        }
    }
    
    // MARK: - Helpers
    
    var durationString: String {
        let formatter = DateComponentsFormatter()
        formatter.allowedUnits = [.hour, .minute, .second]
        formatter.unitsStyle = .abbreviated
        return formatter.string(from: session.duration ?? 0) ?? "0s"
    }
    
    var formattedDate: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: session.startDate)
    }
    
    var statusDisplayName: String {
        switch session.status.lowercased() {
        case "completed": return "Completed"
        case "in_progress": return "In Progress"
        case "scheduled": return "Scheduled"
        default: return session.status.capitalized
        }
    }
    
    var statusColor: Color {
        switch session.status.lowercased() {
        case "completed": return .green
        case "in_progress": return .blue
        case "scheduled": return .orange
        default: return .secondary
        }
    }
    
    func move(from source: IndexSet, to destination: Int) {
        exerciseLogs.move(fromOffsets: source, toOffset: destination)
        
        // Update the order of all affected logs
        Task {
            for (index, log) in exerciseLogs.enumerated() {
                if log.order != index + 1 {
                    try? await log.update(order: index + 1)
                }
            }
            await SyncService.shared.sync()
        }
    }
}
