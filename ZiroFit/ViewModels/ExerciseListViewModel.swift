import Foundation
import Combine
import WatermelonDB

@MainActor
class ExerciseListViewModel: ObservableObject {
    // MARK: - Published Properties
    
    @Published private(set) var exercises: [Exercise] = []
    @Published var searchText = ""
    @Published var selectedCategory: String? = nil
    @Published var selectedMuscleGroup: String? = nil
    @Published var selectedEquipment: String? = nil
    @Published var selectedDifficulty: Exercise.Difficulty? = nil
    @Published var isLoading = false
    @Published var error: Error? = nil
    
    // Available filters
    @Published private(set) var availableCategories: [String] = []
    @Published private(set) var availableMuscleGroups: [String] = []
    @Published private(set) var availableEquipment: [String] = []
    
    // MARK: - Private Properties
    
    private var cancellables = Set<AnyCancellable>()
    private var exerciseObservation: DatabaseHandle?
    
    // MARK: - Initialization
    
    init() {
        setupPublishers()
        loadFilters()
    }
    
    deinit {
        if let observation = exerciseObservation {
            database.collections.get(table: Exercise.table).removeObserver(observation)
        }
    }
    
    // MARK: - Public Methods
    
    func loadExercises() async {
        isLoading = true
        error = nil
        
        do {
            // Load all exercises initially
            exercises = try await Exercise.all()
            
            // Set up observation for changes
            observeExerciseChanges()
        } catch {
            self.error = error
            print("Failed to load exercises: \(error.localizedDescription)")
        }
        
        isLoading = false
    }
    
    func clearFilters() {
        selectedCategory = nil
        selectedMuscleGroup = nil
        selectedEquipment = nil
        selectedDifficulty = nil
    }
    
    // MARK: - Private Methods
    
    private func setupPublishers() {
        // Combine all filter publishers to trigger a refresh when any filter changes
        $searchText
            .combineLatest($selectedCategory, $selectedMuscleGroup, $selectedEquipment, $selectedDifficulty)
            .debounce(for: .milliseconds(300), scheduler: RunLoop.main)
            .sink { [weak self] _ in
                self?.filterExercises()
            }
            .store(in: &cancellables)
    }
    
    private func loadFilters() {
        // Load available categories, muscle groups, and equipment
        availableCategories = Exercise.categories
        availableEquipment = Exercise.equipmentTypes
        
        // Flatten the muscle groups dictionary into a single array
        availableMuscleGroups = Array(Exercise.muscleGroups.keys).sorted()
    }
    
    private func filterExercises() {
        Task {
            do {
                var filteredExercises = exercises
                
                // Apply search filter
                if !searchText.isEmpty {
                    filteredExercises = filteredExercises.filter {
                        $0.name.localizedCaseInsensitiveContains(searchText) ||
                        ($0.description?.localizedCaseInsensitiveContains(searchText) ?? false)
                    }
                }
                
                // Apply category filter
                if let category = selectedCategory {
                    filteredExercises = filteredExercises.filter { $0.category == category }
                }
                
                // Apply muscle group filter
                if let muscleGroup = selectedMuscleGroup {
                    filteredExercises = filteredExercises.filter {
                        $0.primaryMuscleGroup == muscleGroup ||
                        $0.secondaryMuscleGroups.contains(muscleGroup)
                    }
                }
                
                // Apply equipment filter
                if let equipment = selectedEquipment {
                    filteredExercises = filteredExercises.filter { $0.equipment == equipment }
                }
                
                // Apply difficulty filter
                if let difficulty = selectedDifficulty {
                    filteredExercises = filteredExercises.filter { $0.difficulty == difficulty }
                }
                
                // Update on main thread
                await MainActor.run {
                    self.exercises = filteredExercises
                }
                
            } catch {
                self.error = error
                print("Error filtering exercises: \(error.localizedDescription)")
            }
        }
    }
    
    private func observeExerciseChanges() {
        exerciseObservation = database.collections.get(table: Exercise.table).observe { [weak self] changes in
            guard let self = self else { return }
            
            Task {
                do {
                    // Reload exercises when there are changes
                    let updatedExercises = try await Exercise.all()
                    await MainActor.run {
                        self.exercises = updatedExercises
                        self.filterExercises()
                    }
                } catch {
                    print("Failed to update exercises: \(error.localizedDescription)")
                }
            }
        }
    }
}

// MARK: - Preview

extension ExerciseListViewModel {
    static var preview: ExerciseListViewModel {
        let viewModel = ExerciseListViewModel()
        viewModel.exercises = [
            Exercise.preview,
            Exercise(
                name: "Push-up",
                description: "A basic bodyweight exercise that targets the chest, shoulders, and triceps.",
                category: "Chest",
                equipment: "Bodyweight",
                primaryMuscleGroup: "Chest",
                secondaryMuscleGroups: ["Shoulders", "Triceps"],
                difficulty: .beginner,
                isCustom: false,
                isPublic: true
            )
        ]
        return viewModel
    }
}
