import SwiftUI
import WatermelonDB
import PhotosUI

struct ExerciseFormView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var viewModel: ExerciseFormViewModel
    @State private var isSaving = false
    @State private var showError = false
    @State private var errorMessage = ""
    @State private var selectedImage: UIImage?
    @State private var selectedVideoURL: URL?
    
    // For new exercise creation
    init() {
        _viewModel = StateObject(wrappedValue: ExerciseFormViewModel())
    }
    
    // For editing existing exercise
    init(exercise: Exercise) {
        _viewModel = StateObject(wrappedValue: ExerciseFormViewModel(exercise: exercise))
    }
    
    var body: some View {
        NavigationStack {
            Form {
                // Basic Information Section
                Section(header: Text("Basic Information")) {
                    TextField("Exercise Name", text: $viewModel.name)
                        .disableAutocorrection(true)
                    
                    TextEditor(text: $viewModel.exerciseDescription)
                        .frame(minHeight: 100)
                        .overlay(alignment: .topLeading) {
                            if viewModel.exerciseDescription.isEmpty {
                                Text("Description (optional)")
                                    .foregroundColor(Color(.placeholderText))
                                    .padding(.top, 8)
                                    .padding(.leading, 5)
                            }
                        }
                }
                
                // Category & Equipment Section
                Section(header: Text("Classification")) {
                    Picker("Category", selection: $viewModel.category) {
                        ForEach(Exercise.categories, id: \.self) { category in
                            Text(category).tag(category)
                        }
                    }
                    
                    Picker("Equipment", selection: $viewModel.equipment) {
                        ForEach(Exercise.equipmentTypes, id: \.self) { equipment in
                            Text(equipment).tag(equipment)
                        }
                    }
                    
                    Picker("Difficulty", selection: $viewModel.difficulty) {
                        ForEach(Exercise.Difficulty.allCases, id: \.self) { level in
                            Text(level.rawValue).tag(level)
                        }
                    }
                    .pickerStyle(.segmented)
                }
                
                // Muscle Groups Section
                Section(header: Text("Muscle Groups")) {
                    Picker("Primary Muscle Group", selection: $viewModel.primaryMuscleGroup) {
                        ForEach(Exercise.muscleGroups.keys.sorted(), id: \.self) { group in
                            Text(group).tag(group)
                        }
                    }
                    
                    MultipleSelectionList(
                        title: "Secondary Muscle Groups",
                        items: Exercise.muscleGroups.flatMap { $0.value }.sorted(),
                        selection: $viewModel.secondaryMuscleGroups
                    )
                }
                
                // Instructions Section
                Section(header: Text("Instructions")) {
                    ForEach($viewModel.instructions) { $instruction in
                        HStack {
                            TextField("Step \(viewModel.instructions.firstIndex(of: instruction) ?? 0 + 1)", text: $instruction.text)
                            
                            if viewModel.instructions.count > 1 {
                                Button(action: { viewModel.removeInstruction(instruction) }) {
                                    Image(systemName: "minus.circle.fill")
                                        .foregroundColor(.red)
                                }
                                .buttonStyle(.borderless)
                            }
                        }
                    }
                    
                    Button(action: viewModel.addInstruction) {
                        Label("Add Step", systemImage: "plus.circle")
                    }
                }
                
                // Media Section
                Section(header: Text("Media")) {
                    MediaPickerView(
                        onImageSelected: { image in
                            viewModel.selectedImage = image
                        },
                        onVideoSelected: { url in
                            viewModel.selectedVideoURL = url
                        }
                    )
                    
                    if viewModel.isUploadingMedia {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Uploading media...")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                            
                            ProgressView(value: viewModel.uploadProgress, total: 1.0)
                                .progressViewStyle(LinearProgressViewStyle())
                                .tint(.blue)
                        }
                        .padding(.vertical, 8)
                    }
                    
                    if let error = viewModel.mediaUploadError {
                        HStack {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundColor(.red)
                            Text(error)
                                .font(.caption)
                                .foregroundColor(.red)
                        }
                    }
                }
                
                // Visibility Section
                Section {
                    Toggle("Make Public", isOn: $viewModel.isPublic)
                        .tint(.blue)
                } header: {
                    Text("Visibility")
                } footer: {
                    Text("Public exercises can be seen by other users")
                }
                
                // Delete Button (only for existing exercises)
                if viewModel.isEditing {
                    Section {
                        Button(role: .destructive) {
                            // Delete action will be handled in the parent view
                            dismiss()
                            // The actual deletion is handled by the parent view
                        } label: {
                            HStack {
                                Spacer()
                                Text("Delete Exercise")
                                Spacer()
                            }
                        }
                    }
                }
            }
            .navigationTitle(viewModel.isEditing ? "Edit Exercise" : "New Exercise")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .confirmationAction) {
                    if viewModel.isUploadingMedia {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle())
                    } else {
                        Button(viewModel.isEditing ? "Save" : "Add") {
                            saveExercise()
                        }
                        .disabled(!viewModel.isFormValid)
                    }
                }
            }
            .overlay {
                if isSaving {
                    ProgressView()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(Color.black.opacity(0.3))
                        .edgesIgnoringSafeArea(.all)
                }
            }
            .alert("Error", isPresented: $showError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(errorMessage)
            }
        }
    }
    
    private func saveExercise() {
        isSaving = true
        
        Task {
            do {
                if viewModel.isEditing {
                    try await viewModel.updateExercise()
                } else {
                    try await viewModel.createExercise()
                }
                
                await MainActor.run {
                    dismiss()
                }
            } catch {
                await MainActor.run {
                    errorMessage = error.localizedDescription
                    showError = true
                    isSaving = false
                }
            }
        }
    }
}

// MARK: - Multiple Selection List

struct MultipleSelectionList: View {
    let title: String
    let items: [String]
    @Binding var selection: [String]
    
    var body: some View {
        NavigationLink(destination: {
            List {
                ForEach(items, id: \.self) { item in
                    Button(action: {
                        if selection.contains(item) {
                            selection.removeAll { $0 == item }
                        } else {
                            selection.append(item)
                        }
                    }) {
                        HStack {
                            Text(item)
                            Spacer()
                            if selection.contains(item) {
                                Image(systemName: "checkmark")
                                    .foregroundColor(.blue)
                            }
                        }
                    }
                    .foregroundColor(.primary)
                }
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
        }) {
            HStack {
                Text(title)
                Spacer()
                Text(selection.joined(separator: ", "))
                    .foregroundColor(selection.isEmpty ? .secondary : .primary)
                    .lineLimit(1)
            }
        }
    }
}

// MARK: - View Model

@MainActor
class ExerciseFormViewModel: ObservableObject {
    @Published var name: String = ""
    @Published var exerciseDescription: String = ""
    @Published var category: String = Exercise.categories.first ?? "Other"
    @Published var equipment: String = Exercise.equipmentTypes.first ?? "Bodyweight"
    @Published var primaryMuscleGroup: String = Exercise.muscleGroups.keys.sorted().first ?? "Other"
    @Published var secondaryMuscleGroups: [String] = []
    @Published var difficulty: Exercise.Difficulty = .beginner
    @Published var instructions: [InstructionItem] = [InstructionItem()]
    @Published var isPublic: Bool = false
    @Published var imageData: Data? = nil
    @Published var videoURL: String? = nil
    
    private var exercise: Exercise?
    var isEditing: Bool { exercise != nil }
    
    // For new exercise
    init() {}
    
    // For editing existing exercise
    init(exercise: Exercise) {
        self.exercise = exercise
        self.name = exercise.name
        self.exerciseDescription = exercise.description ?? ""
        self.category = exercise.category
        self.equipment = exercise.equipment
        self.primaryMuscleGroup = exercise.primaryMuscleGroup
        self.secondaryMuscleGroups = exercise.secondaryMuscleGroups
        self.difficulty = exercise.difficulty
        self.instructions = exercise.instructions?.map { InstructionItem(text: $0) } ?? [InstructionItem()]
        self.isPublic = exercise.isPublic
        self.videoURL = exercise.videoUrl
        
        // In a real app, you would load the image from the URL
        // For now, we'll just set the image URL
        if let imageUrl = exercise.imageUrl, !imageUrl.isEmpty {
            // Load image from URL in a real app
            // self.imageData = loadImageData(from: imageUrl)
        }
    }
    
    var isFormValid: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !instructions.isEmpty &&
        instructions.allSatisfy { !$0.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    }
    
    func addInstruction() {
        instructions.append(InstructionItem())
    }
    
    func removeInstruction(_ instruction: InstructionItem) {
        if let index = instructions.firstIndex(where: { $0.id == instruction.id }) {
            instructions.remove(at: index)
        }
    }
    
    func createExercise() async throws {
        // In a real app, you would upload the image and video to a server
        // and get back URLs to store in the database
        let imageUrl: String? = nil // Replace with actual URL after upload
        let videoUrl: String? = videoURL // In a real app, this would be the uploaded video URL
        
        let exercise = Exercise(
            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
            description: exerciseDescription.trimmingCharacters(in: .whitespacesAndNewlines),
            category: category,
            equipment: equipment,
            primaryMuscleGroup: primaryMuscleGroup,
            secondaryMuscleGroups: secondaryMuscleGroups,
            difficulty: difficulty,
            instructions: instructions.map { $0.text },
            videoUrl: videoUrl,
            imageUrl: imageUrl,
            isCustom: true,
            isPublic: isPublic
        )
        
        try await exercise.save()
    }
    
    func updateExercise() async throws {
        guard var exercise = exercise else { return }
        
        // In a real app, you would handle image and video updates here
        // For now, we'll just pass the existing values
        try await exercise.update(
            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
            description: exerciseDescription.trimmingCharacters(in: .whitespacesAndNewlines),
            category: category,
            equipment: equipment,
            primaryMuscleGroup: primaryMuscleGroup,
            secondaryMuscleGroups: secondaryMuscleGroups,
            difficulty: difficulty,
            instructions: instructions.map { $0.text },
            videoUrl: videoURL,
            imageUrl: nil, // In a real app, you would handle the image URL here
            isPublic: isPublic
        )
    }
}

// MARK: - Instruction Item Model

struct InstructionItem: Identifiable, Equatable {
    let id = UUID()
    var text: String = ""
    
    static func == (lhs: InstructionItem, rhs: InstructionItem) -> Bool {
        lhs.id == rhs.id
    }
}

// MARK: - Preview

#Preview("New Exercise") {
    NavigationStack {
        ExerciseFormView()
    }
}

#Preview("Edit Exercise") {
    NavigationStack {
        ExerciseFormView(exercise: Exercise.preview)
    }
}
