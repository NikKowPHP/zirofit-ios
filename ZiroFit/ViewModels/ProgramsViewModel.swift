import Foundation
import WatermelonDB
import Combine
import SwiftUI

@MainActor
final class ProgramsViewModel: ObservableObject {
    @Published private(set) var publicTemplates: [WorkoutTemplate] = []
    @Published private(set) var myTemplates: [WorkoutTemplate] = []
    @Published private(set) var programs: [WorkoutProgram] = []
    @Published private(set) var isLoading = false
    @Published var error: Error?
    @Published var selectedTemplate: WorkoutTemplate?
    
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
                        await self?.loadTemplates()
                    }
                } else {
                    self?.publicTemplates = []
                    self?.myTemplates = []
                }
            }
            .store(in: &cancellables)
    }
    
    // MARK: - Data Loading
    
    func loadTemplates() async {
        guard authService?.isAuthenticated == true else { return }
        
        do {
            isLoading = true
            
            // Load public templates
            publicTemplates = try await WorkoutTemplate.findPublicTemplates()
            
            // Load user's templates
            if let userId = authService?.currentUser?.id {
                myTemplates = try await WorkoutTemplate.findByCreator(userId)
                programs = try await WorkoutProgram.findByTrainer(userId)
            }
            
            isLoading = false
        } catch {
            self.error = error
            isLoading = false
        }
    }
    
    // MARK: - Actions
    
    func refresh() async {
        // First try to sync with the server
        await SyncService.shared.sync()
        
        // Then refresh the local data
        await loadTemplates()
    }
    
    func startGuidedWorkout(from template: WorkoutTemplate) async throws -> WorkoutSession {
        guard let userId = authService?.currentUser?.id else {
            throw NSError(domain: "ProgramsViewModel", code: 401, userInfo: [NSLocalizedDescriptionKey: "Not authenticated"])
        }
        
        // Create a new workout session from the template
        let session = try await WorkoutSession.create(
            clientId: userId, // For now, assume trainer is starting for themselves
            trainerId: userId,
            workoutTemplateId: template.id,
            status: .planned,
            startTime: Date().timeIntervalSince1970
        )
        
        // Pre-populate exercise logs from template exercises
        let templateExercises = try await template.getTemplateExercises()
        for (index, templateExercise) in templateExercises.enumerated() {
            guard let exercise = try await templateExercise.getExercise() else { continue }
            
            _ = try await session.addExerciseLog(
                exercise: exercise,
                templateExercise: templateExercise,
                orderIndex: index,
                notes: templateExercise.notes
            )
        }
        
        return session
    }
    
    // MARK: - Helpers
    
    func templateExerciseCount(_ template: WorkoutTemplate) async -> Int {
        do {
            let exercises = try await template.getTemplateExercises()
            return exercises.count
        } catch {
            return 0
        }
    }
    
    func templateEstimatedDuration(_ template: WorkoutTemplate) async -> TimeInterval {
        do {
            let exercises = try await template.getTemplateExercises()
            var totalDuration: TimeInterval = 0
            
            for templateExercise in exercises {
                // Estimate: 3 minutes per exercise + rest time
                totalDuration += 180 // 3 minutes base
                if let restSeconds = templateExercise.restSeconds {
                    totalDuration += Double(restSeconds) * Double(templateExercise.sets ?? 1)
                }
            }
            
            return totalDuration
        } catch {
            return 0
        }
    }
    func templates(for program: WorkoutProgram) -> [WorkoutTemplate] {
        (myTemplates + publicTemplates).filter { $0.programId == program.id }
    }
}

// MARK: - Preview Helpers

extension ProgramsViewModel {
    static func previewWithTemplates(_ templates: [WorkoutTemplate] = []) -> ProgramsViewModel {
        let viewModel = ProgramsViewModel()
        viewModel.publicTemplates = templates.filter { $0.isPublic }
        viewModel.myTemplates = templates.filter { !$0.isPublic }
        return viewModel
    }
}

