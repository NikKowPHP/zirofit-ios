import SwiftUI

struct ExerciseFilterView: View {
    @ObservedObject var viewModel: ExerciseListViewModel
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationStack {
            Form {
                // Category Filter
                Section(header: Text("Category")) {
                    Picker("Category", selection: $viewModel.selectedCategory) {
                        Text("All Categories").tag(nil as String?)
                        ForEach(viewModel.availableCategories, id: \.self) { category in
                            Text(category).tag(category as String?)
                        }
                    }
                    .pickerStyle(.inline)
                }
                
                // Muscle Group Filter
                Section(header: Text("Muscle Group")) {
                    Picker("Muscle Group", selection: $viewModel.selectedMuscleGroup) {
                        Text("All Muscle Groups").tag(nil as String?)
                        ForEach(viewModel.availableMuscleGroups, id: \.self) { group in
                            Text(group).tag(group as String?)
                        }
                    }
                    .pickerStyle(.inline)
                }
                
                // Equipment Filter
                Section(header: Text("Equipment")) {
                    Picker("Equipment", selection: $viewModel.selectedEquipment) {
                        Text("All Equipment").tag(nil as String?)
                        ForEach(viewModel.availableEquipment, id: \.self) { equipment in
                            Text(equipment).tag(equipment as String?)
                        }
                    }
                    .pickerStyle(.inline)
                }
                
                // Difficulty Filter
                Section(header: Text("Difficulty")) {
                    Picker("Difficulty", selection: $viewModel.selectedDifficulty) {
                        Text("All Levels").tag(nil as Exercise.Difficulty?)
                        ForEach(Exercise.Difficulty.allCases, id: \.self) { difficulty in
                            Text(difficulty.rawValue).tag(difficulty as Exercise.Difficulty?)
                        }
                    }
                    .pickerStyle(.segmented)
                }
            }
            .navigationTitle("Filters")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Clear All") {
                        viewModel.clearFilters()
                    }
                    .disabled(!viewModel.hasActiveFilters)
                }
                
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
}

// MARK: - Preview

#Preview {
    ExerciseFilterView(viewModel: ExerciseListViewModel.preview)
}
