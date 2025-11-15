import SwiftUI
import WatermelonDB

struct AddExerciseToWorkoutView: View {
    @ObservedObject var viewModel: WorkoutSessionViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var searchText = ""
    @State private var selectedMuscleGroup: String? = nil
    @State private var isLoading = false
    @State private var exercises: [Exercise] = []
    @State private var error: Error?
    
    private let muscleGroups = [
        "Chest", "Back", "Shoulders", "Biceps", "Triceps",
        "Legs", "Quads", "Hamstrings", "Glutes", "Calves",
        "Core", "Forearms", "Traps", "Lats"
    ].sorted()
    
    var filteredExercises: [Exercise] {
        var filtered = exercises
        
        // Filter by search text
        if !searchText.isEmpty {
            filtered = filtered.filter {
                $0.name.localizedCaseInsensitiveContains(searchText) ||
                $0.equipment.localizedCaseInsensitiveContains(searchText)
            }
        }
        
        // Filter by muscle group
        if let muscleGroup = selectedMuscleGroup {
            filtered = filtered.filter {
                $0.primaryMuscleGroup.localizedCaseInsensitiveContains(muscleGroup) ||
                $0.secondaryMuscleGroups?.contains(where: { $0.localizedCaseInsensitiveContains(muscleGroup) }) == true
            }
        }
        
        return filtered.sorted { $0.name < $1.name }
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Search bar
                SearchBar(text: $searchText, placeholder: "Search exercises...")
                    .padding()
                
                // Muscle group filter
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        Button(action: { selectedMuscleGroup = nil }) {
                            Text("All")
                                .font(.subheadline)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 8)
                                .background(selectedMuscleGroup == nil ? Color.blue : Color(.systemGray5))
                                .foregroundColor(selectedMuscleGroup == nil ? .white : .primary)
                                .cornerRadius(20)
                        }
                        
                        ForEach(muscleGroups, id: \.self) { group in
                            Button(action: { 
                                selectedMuscleGroup = selectedMuscleGroup == group ? nil : group 
                            }) {
                                Text(group)
                                    .font(.subheadline)
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 8)
                                    .background(selectedMuscleGroup == group ? Color.blue : Color(.systemGray5))
                                    .foregroundColor(selectedMuscleGroup == group ? .white : .primary)
                                    .cornerRadius(20)
                            }
                        }
                    }
                    .padding(.horizontal)
                    .padding(.bottom, 8)
                }
                
                // Exercise list
                if isLoading {
                    ProgressView("Loading exercises...")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if filteredExercises.isEmpty {
                    emptyStateView
                } else {
                    List {
                        ForEach(filteredExercises) { exercise in
                            Button(action: {
                                addExercise(exercise)
                            }) {
                                ExerciseRow(exercise: exercise)
                            }
                        }
                    }
                    .listStyle(.plain)
                }
            }
            .navigationTitle("Add Exercise")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
            .alert("Error", isPresented: .constant(error != nil)) {
                Button("OK", role: .cancel) {
                    error = nil
                }
            } message: {
                Text(error?.localizedDescription ?? "An unknown error occurred")
            }
        }
        .task {
            await loadExercises()
        }
    }
    
    // MARK: - Subviews
    
    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 40))
                .foregroundColor(.secondary)
                .opacity(0.5)
            
            if searchText.isEmpty && selectedMuscleGroup == nil {
                Text("No Exercises Found")
                    .font(.headline)
                
                Text("Add exercises to your library to get started")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
                
                NavigationLink(destination: Text("Add Exercise View")) {
                    Label("Add Exercise", systemImage: "plus.circle.fill")
                        .font(.headline)
                        .padding()
                        .background(Color.blue)
                        .foregroundColor(.white)
                        .cornerRadius(10)
                }
                .padding(.top, 8)
            } else {
                Text("No Matching Exercises")
                    .font(.headline)
                
                Text("Try a different search term or muscle group")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    // MARK: - Actions
    
    private func loadExercises() async {
        isLoading = true
        
        do {
            exercises = try await Exercise.getAll()
            isLoading = false
        } catch {
            self.error = error
            isLoading = false
        }
    }
    
    private func addExercise(_ exercise: Exercise) {
        Task {
            let success = await viewModel.addExerciseLog(exercise)
            if success {
                dismiss()
            }
        }
    }
}

// MARK: - Subcomponents

private struct ExerciseRow: View {
    let exercise: Exercise
    
    var body: some View {
        HStack(spacing: 12) {
            // Exercise icon based on muscle group
            ZStack {
                Circle()
                    .fill(Color.blue.opacity(0.1))
                    .frame(width: 40, height: 40)
                
                Image(systemName: iconForMuscleGroup(exercise.primaryMuscleGroup))
                    .foregroundColor(.blue)
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(exercise.name)
                    .font(.subheadline)
                    .fontWeight(.medium)
                
                if !exercise.equipment.isEmpty {
                    Text(exercise.equipment)
                        .font(.caption2)
                        .foregroundColor(.secondary)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color(.systemGray6))
                        .cornerRadius(4)
                }
            }
            
            Spacer()
            
            Image(systemName: "plus.circle.fill")
                .foregroundColor(.blue)
        }
        .padding(.vertical, 8)
    }
    
    private func iconForMuscleGroup(_ muscleGroup: String) -> String {
        switch muscleGroup.lowercased() {
        case "chest": return "flame.fill"
        case "back": return "arrow.triangle.branch"
        case "shoulders": return "dot.arrowtriangles.up.right.down.left.circle"
        case "biceps": return "arrow.up.and.down.circle"
        case "triceps": return "arrow.up.and.down.circle.fill"
        case "legs", "quads", "hamstrings", "glutes": return "figure.walk"
        case "calves": return "arrow.down.circle"
        case "core", "abs": return "circle.grid.cross"
        default: return "dumbbell"
        }
    }
}

// MARK: - Preview

struct AddExerciseToWorkoutView_Previews: PreviewProvider {
    static var previews: some View {
        let session = WorkoutSession(
            clientId: "client123",
            workoutTemplateId: "template123",
            status: "in_progress",
            startTime: Date(),
            endTime: nil,
            notes: nil,
            createdAt: Date().timeIntervalSince1970,
            updatedAt: Date().timeIntervalSince1970
        )
        
        let viewModel = WorkoutSessionViewModel(session: session)
        
        return NavigationView {
            AddExerciseToWorkoutView(viewModel: viewModel)
        }
    }
}
