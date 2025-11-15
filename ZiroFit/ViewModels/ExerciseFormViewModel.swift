import Foundation
import WatermelonDB
import UIKit

@MainActor
class ExerciseFormViewModel: ObservableObject {
    // MARK: - Published Properties
    
    @Published var name: String = ""
    @Published var exerciseDescription: String = ""
    @Published var category: String = Exercise.categories.first ?? "Other"
    @Published var equipment: String = Exercise.equipmentTypes.first ?? "Bodyweight"
    @Published var primaryMuscleGroup: String = Exercise.muscleGroups.keys.sorted().first ?? "Other"
    @Published var secondaryMuscleGroups: [String] = []
    @Published var difficulty: Exercise.Difficulty = .beginner
    @Published var instructions: [InstructionItem] = [InstructionItem()]
    @Published var isPublic: Bool = false
    
    // Media Properties
    @Published var selectedImage: UIImage?
    @Published var selectedVideoURL: URL?
    @Published var isUploadingMedia: Bool = false
    @Published var uploadProgress: Double = 0
    @Published var mediaUploadError: String?
    
    private var exercise: Exercise?
    private let mediaService = MediaService.shared
    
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
        
        // Load existing media if available
        if let imageUrl = exercise.imageUrl, !imageUrl.isEmpty {
            Task { await loadImage(from: imageUrl) }
        }
    }
    
    // MARK: - Media Handling
    
    func uploadMedia() async throws -> (imageUrl: String?, videoUrl: String?) {
        var imageUrl: String? = nil
        var videoUrl: String? = nil
        
        // Upload image if selected
        if let image = selectedImage {
            do {
                isUploadingMedia = true
                uploadProgress = 0.3
                imageUrl = try await mediaService.uploadImage(image)
                uploadProgress = 0.6
            } catch {
                mediaUploadError = "Failed to upload image: \(error.localizedDescription)"
                throw error
            }
        }
        
        // Upload video if selected
        if let videoURL = selectedVideoURL {
            do {
                videoUrl = try await mediaService.uploadVideo(at: videoURL)
                uploadProgress = 1.0
            } catch {
                mediaUploadError = "Failed to upload video: \(error.localizedDescription)"
                throw error
            }
        }
        
        isUploadingMedia = false
        return (imageUrl, videoUrl)
    }
    
    private func loadImage(from urlString: String) async {
        do {
            let image = try await mediaService.downloadImage(from: urlString)
            await MainActor.run {
                self.selectedImage = image
            }
        } catch {
            print("Failed to load image: \(error.localizedDescription)")
        }
    }
    
    // MARK: - CRUD Operations
    
    func createExercise() async throws {
        // Upload media first
        let (imageUrl, videoUrl) = try await uploadMedia()
        
        // Create exercise with media URLs
        let exercise = Exercise(
            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
            description: exerciseDescription.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : exerciseDescription.trimmingCharacters(in: .whitespacesAndNewlines),
            category: category,
            equipment: equipment,
            primaryMuscleGroup: primaryMuscleGroup,
            secondaryMuscleGroups: secondaryMuscleGroups,
            difficulty: difficulty,
            instructions: instructions.map { $0.text },
            videoUrl: videoUrl,
            imageUrl: imageUrl,
            isCustom: true,
            createdBy: nil, // Will be set by the server based on auth
            isPublic: isPublic
        )
        
        try await exercise.save()
    }
    
    func updateExercise() async throws {
        guard var exercise = exercise else { return }
        
        // Upload new media if selected
        let (imageUrl, videoUrl) = try await uploadMedia()
        
        // Update exercise with new data and media URLs
        // Only update the image/video URL if new media was uploaded
        try await exercise.update(
            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
            description: exerciseDescription.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : exerciseDescription.trimmingCharacters(in: .whitespacesAndNewlines),
            category: category,
            equipment: equipment,
            primaryMuscleGroup: primaryMuscleGroup,
            secondaryMuscleGroups: secondaryMuscleGroups,
            difficulty: difficulty,
            instructions: instructions.map { $0.text },
            videoUrl: videoUrl ?? exercise.videoUrl,  // Keep existing if no new video
            imageUrl: imageUrl ?? exercise.imageUrl,  // Keep existing if no new image
            isPublic: isPublic
        )
        
        // Clean up old media if it was replaced
        if let oldImageUrl = exercise.imageUrl, 
           let newImageUrl = imageUrl, 
           oldImageUrl != newImageUrl {
            // In a real app, you would call your API to delete the old image
            // await mediaService.deleteMedia(at: oldImageUrl)
        }
        
        if let oldVideoUrl = exercise.videoUrl,
           let newVideoUrl = videoUrl,
           oldVideoUrl != newVideoUrl {
            // In a real app, you would call your API to delete the old video
            // await mediaService.deleteMedia(at: oldVideoUrl)
        }
    }
    
    // MARK: - Validation
    
    var isFormValid: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !instructions.isEmpty &&
        instructions.allSatisfy { !$0.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty } &&
        !isUploadingMedia
    }
    
    var isMediaUploading: Bool {
        isUploadingMedia
    }
    
    // MARK: - Instruction Management
    
    func addInstruction() {
        instructions.append(InstructionItem())
    }
    
    func removeInstruction(_ instruction: InstructionItem) {
        if let index = instructions.firstIndex(where: { $0.id == instruction.id }) {
            instructions.remove(at: index)
        }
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
