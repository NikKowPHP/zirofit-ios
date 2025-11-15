import Foundation
import WatermelonDB
import Combine

@MainActor
final class ExerciseLogViewModel: ObservableObject {
    @Published var exerciseLog: ClientExerciseLog
    @Published var exercise: Exercise?
    @Published var sets: [ExerciseSet] = []
    @Published var isLoading = false
    @Published var error: Error?
    @Published var showAddSet = false
    @Published var selectedSet: ExerciseSet?
    
    // Form state for adding/editing sets
    @Published var weight: String = ""
    @Published var reps: String = ""
    @Published var rpe: Double = 0
    @Published var notes: String = ""
    @Published var setType: ExerciseSet.SetType = .working
    
    // Set templates for quick add
    let repRanges = ["5", "8", "10", "12", "15", "20"]
    let weightIncrements = [0.5, 1.0, 2.5, 5.0, 10.0]
    
    private var cancellables = Set<AnyCancellable>()
    private var observationToken: AnyCancellable?
    
    init(exerciseLog: ClientExerciseLog) {
        self.exerciseLog = exerciseLog
        
        // Set up observation for exercise log changes
        observeExerciseLog()
    }
    
    private func observeExerciseLog() {
        observationToken = exerciseLog.observe()
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    if case .failure(let error) = completion {
                        self?.error = error
                    }
                },
                receiveValue: { [weak self] log in
                    self?.exerciseLog = log
                    self?.loadData()
                }
            )
    }
    
    func loadData() {
        isLoading = true
        
        Task {
            do {
                // Load exercise details
                exercise = try await exerciseLog.exercise.fetch()
                
                // Load sets for this exercise log
                sets = try await exerciseLog.exerciseSets.fetch()
                    .sorted { $0.order < $1.order }
                
                isLoading = false
            } catch {
                self.error = error
                isLoading = false
            }
        }
    }
    
    func addSet() {
        guard let weight = Double(weight), !reps.isEmpty else { return }
        
        Task {
            do {
                let order = (sets.map(\.order).max() ?? 0) + 1
                let _ = try await ExerciseSet.create(
                    exerciseLogId: exerciseLog.id,
                    order: order,
                    weight: weight,
                    reps: Int(reps) ?? 0,
                    rpe: rpe > 0 ? rpe : nil,
                    notes: notes.isEmpty ? nil : notes,
                    type: setType
                )
                
                // Reset form
                resetForm()
                
                // Reload data
                await loadData()
                await SyncService.shared.sync()
            } catch {
                self.error = error
            }
        }
    }
    
    func updateSet(_ set: ExerciseSet) {
        Task {
            do {
                try await set.update(
                    weight: set.weight,
                    reps: set.reps,
                    rpe: set.rpe,
                    notes: set.notes,
                    type: set.type
                )
                await SyncService.shared.sync()
            } catch {
                self.error = error
            }
        }
    }
    
    func deleteSet(_ set: ExerciseSet) {
        Task {
            do {
                try await set.markAsDeleted()
                sets.removeAll { $0.id == set.id }
                await reorderSets()
                await SyncService.shared.sync()
            } catch {
                self.error = error
            }
        }
    }
    
    private func reorderSets() async {
        for (index, set) in sets.enumerated() {
            if set.order != index + 1 {
                try? await set.update(order: index + 1)
            }
        }
    }
    
    func prepareForEdit(_ set: ExerciseSet) {
        selectedSet = set
        weight = String(format: "%.1f", set.weight)
        reps = "\(set.reps ?? 0)"
        rpe = set.rpe ?? 0
        notes = set.notes ?? ""
        setType = set.type
        showAddSet = true
    }
    
    func updateSelectedSet() {
        guard let set = selectedSet, 
              let weight = Double(weight), 
              let reps = Int(reps) else { return }
        
        Task {
            do {
                try await set.update(
                    weight: weight,
                    reps: reps,
                    rpe: rpe > 0 ? rpe : nil,
                    notes: notes.isEmpty ? nil : notes,
                    type: setType
                )
                
                // Reset form and reload
                resetForm()
                await loadData()
                await SyncService.shared.sync()
            } catch {
                self.error = error
            }
        }
    }
    
    func resetForm() {
        selectedSet = nil
        weight = ""
        reps = ""
        rpe = 0
        notes = ""
        setType = .working
    }
    
    func duplicateSet(_ set: ExerciseSet) {
        Task {
            do {
                let order = (sets.map(\.order).max() ?? 0) + 1
                _ = try await ExerciseSet.create(
                    exerciseLogId: exerciseLog.id,
                    order: order,
                    weight: set.weight,
                    reps: set.reps ?? 0,
                    rpe: set.rpe,
                    notes: set.notes,
                    type: set.type
                )
                
                await loadData()
                await SyncService.shared.sync()
            } catch {
                self.error = error
            }
        }
    }
    
    // MARK: - Helpers
    
    var totalVolume: Double {
        sets.reduce(0) { $0 + ($1.weight * Double($1.reps ?? 0)) }
    }
    
    var averageIntensity: Double {
        guard !sets.isEmpty else { return 0 }
        return sets.reduce(0) { $0 + ($1.intensity ?? 0) } / Double(sets.count)
    }
    
    var suggestedNextWeight: Double? {
        guard let lastSet = sets.sorted(by: { $0.order > $1.order }).first else {
            return nil
        }
        
        // Simple progression: add 2.5kg if last set was easy (RPE < 7), same weight otherwise
        if let rpe = lastSet.rpe, rpe < 7 {
            return (lastSet.weight * 10).rounded() / 10 + 2.5
        }
        
        return lastSet.weight
    }
    
    func quickAddSet(weight: Double, reps: Int) {
        self.weight = String(format: "%.1f", weight)
        self.reps = "\(reps)"
        addSet()
    }
}
