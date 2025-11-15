import SwiftUI
import WatermelonDB

struct ExerciseDetailView: View {
    let exercise: Exercise
    @State private var isEditing = false
    @State private var showingDeleteAlert = false
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Header with image/video
                exerciseHeader
                
                // Exercise details
                VStack(alignment: .leading, spacing: 16) {
                    // Basic info
                    VStack(alignment: .leading, spacing: 8) {
                        Text(exercise.name)
                            .font(.largeTitle)
                            .fontWeight(.bold)
                        
                        HStack(spacing: 12) {
                            InfoChip(text: exercise.category, systemImage: "tag")
                            InfoChip(text: exercise.equipment, systemImage: "wrench.and.screwdriver")
                            InfoChip(text: exercise.difficulty.rawValue, systemImage: "chart.bar")
                        }
                    }
                    
                    Divider()
                    
                    // Primary and secondary muscle groups
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Muscle Groups")
                            .font(.headline)
                        
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text("Primary:")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                                Text(exercise.primaryMuscleGroup)
                                    .font(.subheadline)
                            }
                            
                            if !exercise.secondaryMuscleGroups.isEmpty {
                                HStack(alignment: .top) {
                                    Text("Secondary:")
                                        .font(.subheadline)
                                        .foregroundColor(.secondary)
                                    Text(exercise.secondaryMuscleGroups.joined(separator: ", "))
                                        .font(.subheadline)
                                        .lineLimit(2)
                                }
                            }
                        }
                    }
                    
                    // Description
                    if let description = exercise.description, !description.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Description")
                                .font(.headline)
                            Text(description)
                                .font(.body)
                                .foregroundColor(.secondary)
                        }
                    }
                    
                    // Instructions
                    if let instructions = exercise.instructions, !instructions.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Instructions")
                                .font(.headline)
                            
                            VStack(alignment: .leading, spacing: 8) {
                                ForEach(Array(instructions.enumerated()), id: \.offset) { index, instruction in
                                    HStack(alignment: .top, spacing: 8) {
                                        Text("\(index + 1).")
                                            .fontWeight(.medium)
                                        Text(instruction)
                                            .fixedSize(horizontal: false, vertical: true)
                                    }
                                    .padding(.vertical, 4)
                                }
                            }
                        }
                    }
                }
                .padding()
                
                Spacer()
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Menu {
                    Button(action: { isEditing = true }) {
                        Label("Edit Exercise", systemImage: "pencil")
                    }
                    
                    Button(role: .destructive, action: { showingDeleteAlert = true }) {
                        Label("Delete Exercise", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
        }
        .sheet(isPresented: $isEditing) {
            NavigationStack {
                ExerciseFormView(exercise: exercise)
            }
        }
        .alert("Delete Exercise", isPresented: $showingDeleteAlert) {
            Button("Cancel", role: .cancel) {}
            Button("Delete", role: .destructive, action: deleteExercise)
        } message: {
            Text("Are you sure you want to delete this exercise? This action cannot be undone.")
        }
    }
    
    private var exerciseHeader: some View {
        ZStack(alignment: .bottomTrailing) {
            // Placeholder for exercise image/video
            Rectangle()
                .fill(Color.gray.opacity(0.2))
                .aspectRatio(16/9, contentMode: .fit)
                .overlay {
                    if let imageUrl = exercise.imageUrl, !imageUrl.isEmpty {
                        // In a real app, you would load the image here
                        Image(systemName: "photo")
                            .font(.largeTitle)
                            .foregroundColor(.gray)
                    } else {
                        Image(systemName: "dumbbell.fill")
                            .font(.system(size: 60))
                            .foregroundColor(.gray)
                    }
                }
            
            // Play button for video
            if let videoUrl = exercise.videoUrl, !videoUrl.isEmpty {
                Button(action: playVideo) {
                    Image(systemName: "play.circle.fill")
                        .font(.system(size: 50))
                        .foregroundColor(.white)
                        .shadow(radius: 5)
                        .padding()
                }
            }
        }
    }
    
    private func playVideo() {
        // In a real app, you would present a video player here
        print("Playing video for \(exercise.name)")
    }
    
    private func deleteExercise() {
        Task {
            do {
                try await exercise.delete()
                dismiss()
            } catch {
                print("Failed to delete exercise: \(error.localizedDescription)")
            }
        }
    }
}

// MARK: - Info Chip View

struct InfoChip: View {
    let text: String
    let systemImage: String
    
    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: systemImage)
                .imageScale(.small)
            Text(text)
                .font(.caption)
                .lineLimit(1)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Color.gray.opacity(0.2))
        .cornerRadius(8)
    }
}

// MARK: - Preview

#Preview {
    NavigationStack {
        ExerciseDetailView(exercise: Exercise.preview)
    }
}
