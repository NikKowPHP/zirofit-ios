import SwiftUI
import WatermelonDB

struct ExerciseListView: View {
    @StateObject private var viewModel = ExerciseListViewModel()
    @State private var showingFilters = false
    @State private var showingNewExercise = false
    
    var body: some View {
        NavigationStack {
            Group {
                if viewModel.isLoading {
                    ProgressView("Loading exercises...")
                } else if viewModel.exercises.isEmpty {
                    ContentUnavailableView(
                        "No Exercises",
                        systemImage: "dumbbell.fill",
                        description: Text("Get started by adding your first exercise.")
                    )
                } else {
                    exerciseList
                }
            }
            .navigationTitle("Exercises")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: { showingNewExercise = true }) {
                        Image(systemName: "plus")
                    }
                }
                
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(action: { showingFilters = true }) {
                        Label("Filters", systemImage: "line.3.horizontal.decrease.circle")
                            .symbolVariant(viewModel.hasActiveFilters ? .fill : .none)
                    }
                }
            }
            .searchable(text: $viewModel.searchText, prompt: "Search exercises")
            .refreshable { await viewModel.loadExercises() }
            .task { await viewModel.loadExercises() }
            .sheet(isPresented: $showingNewExercise) {
                NavigationStack {
                    ExerciseFormView()
                }
            }
            .sheet(isPresented: $showingFilters) {
                ExerciseFilterView(viewModel: viewModel)
            }
        }
    }
    
    private var exerciseList: some View {
        List {
            ForEach(viewModel.exercises) { exercise in
                NavigationLink(destination: ExerciseDetailView(exercise: exercise)) {
                    ExerciseRowView(exercise: exercise)
                }
            }
        }
        .listStyle(.insetGrouped)
        .overlay {
            if viewModel.isFiltering && viewModel.exercises.isEmpty {
                ContentUnavailableView(
                    "No Results",
                    systemImage: "magnifyingglass",
                    description: Text("Try adjusting your search or filters.")
                )
            }
        }
    }
}

// MARK: - Exercise Row View

struct ExerciseRowView: View {
    let exercise: Exercise
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            // Exercise icon/thumbnail placeholder
            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.blue.opacity(0.1))
                    .frame(width: 50, height: 50)
                
                Image(systemName: "dumbbell.fill")
                    .foregroundColor(.blue)
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(exercise.name)
                    .font(.headline)
                
                HStack {
                    Text(exercise.category)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    
                    Text("•")
                        .foregroundColor(.secondary)
                    
                    Text(exercise.equipment)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                
                if !exercise.secondaryMuscleGroups.isEmpty {
                    Text(exercise.secondaryMuscleGroups.joined(separator: ", "))
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
            }
            
            Spacer()
            
            // Difficulty indicator
            Text(exercise.difficulty.rawValue)
                .font(.caption)
                .foregroundColor(.white)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(difficultyColor)
                .cornerRadius(4)
        }
        .padding(.vertical, 8)
    }
    
    private var difficultyColor: Color {
        switch exercise.difficulty {
        case .beginner: return .green
        case .intermediate: return .blue
        case .advanced: return .orange
        case .expert: return .red
        }
    }
}

// MARK: - Preview

#Preview {
    ExerciseListView()
        .environmentObject(ExerciseListViewModel.preview)
}
