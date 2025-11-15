import Foundation
import WatermelonDB

// MARK: - Exercise Model

final class Exercise: Model, Identifiable, Hashable {
    static var table: String { "exercises" }
    
    // MARK: - Properties
    
    @field var name: String
    @field var description: String?
    @field var category: String
    @field var equipment: String
    @field var primaryMuscleGroup: String
    @field var secondaryMuscleGroups: [String]
    @field var difficulty: Difficulty
    @field var instructions: [String]?
    @field var videoUrl: String?
    @field var imageUrl: String?
    @field var isCustom: Bool
    @field var createdBy: String?
    @field var isPublic: Bool
    @field var createdAt: Double
    @field var updatedAt: Double
    
    // Relationships
    @lazy var templateExercises = children(WorkoutTemplateExercise.self, "exercise_id")
    @lazy var exerciseLogs = children(ClientExerciseLog.self, "exercise_id")
    
    // MARK: - Enums
    
    enum Difficulty: String, Codable, CaseIterable {
        case beginner = "Beginner"
        case intermediate = "Intermediate"
        case advanced = "Advanced"
        case expert = "Expert"
    }
    
    // MARK: - Initialization
    
    init(
        name: String,
        description: String? = nil,
        category: String = "Other",
        equipment: String = "Bodyweight",
        primaryMuscleGroup: String = "Other",
        secondaryMuscleGroups: [String] = [],
        difficulty: Difficulty = .beginner,
        instructions: [String]? = nil,
        videoUrl: String? = nil,
        imageUrl: String? = nil,
        isCustom: Bool = true,
        createdBy: String? = nil,
        isPublic: Bool = false,
        createdAt: Double = Date().timeIntervalSince1970,
        updatedAt: Double = Date().timeIntervalSince1970
    ) {
        self.name = name
        self.description = description
        self.category = category
        self.equipment = equipment
        self.primaryMuscleGroup = primaryMuscleGroup
        self.secondaryMuscleGroups = secondaryMuscleGroups
        self.difficulty = difficulty
        self.instructions = instructions
        self.videoUrl = videoUrl
        self.imageUrl = imageUrl
        self.isCustom = isCustom
        self.createdBy = createdBy
        self.isPublic = isPublic
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
    
    // MARK: - WatermelonDB
    
    required init(unsafeData: [String: Any]) throws {
        try super.init(unsafeData: unsafeData)
        
        name = unsafeData["name"] as? String ?? ""
        description = unsafeData["description"] as? String
        category = unsafeData["category"] as? String ?? "Other"
        equipment = unsafeData["equipment"] as? String ?? "Bodyweight"
        primaryMuscleGroup = unsafeData["primary_muscle_group"] as? String ?? "Other"
        secondaryMuscleGroups = unsafeData["secondary_muscle_groups"] as? [String] ?? []
        difficulty = Difficulty(rawValue: unsafeData["difficulty"] as? String ?? "") ?? .beginner
        instructions = unsafeData["instructions"] as? [String]
        videoUrl = unsafeData["video_url"] as? String
        imageUrl = unsafeData["image_url"] as? String
        isCustom = unsafeData["is_custom"] as? Bool ?? true
        createdBy = unsafeData["created_by"] as? String
        isPublic = unsafeData["is_public"] as? Bool ?? false
        createdAt = unsafeData["created_at"] as? Double ?? Date().timeIntervalSince1970
        updatedAt = unsafeData["updated_at"] as? Double ?? Date().timeIntervalSince1970
    }
    
    override func encode() -> [String: Any] {
        var dict = super.encode()
        dict["name"] = name
        dict["description"] = description
        dict["category"] = category
        dict["equipment"] = equipment
        dict["primary_muscle_group"] = primaryMuscleGroup
        dict["secondary_muscle_groups"] = secondaryMuscleGroups
        dict["difficulty"] = difficulty.rawValue
        dict["instructions"] = instructions
        dict["video_url"] = videoUrl
        dict["image_url"] = imageUrl
        dict["is_custom"] = isCustom
        dict["created_by"] = createdBy
        dict["is_public"] = isPublic
        dict["created_at"] = createdAt
        dict["updated_at"] = updatedAt
        return dict
    }
    
    // MARK: - CRUD Operations
    
    @discardableResult
    static func create(
        name: String,
        description: String? = nil,
        category: String = "Other",
        equipment: String = "Bodyweight",
        primaryMuscleGroup: String = "Other",
        secondaryMuscleGroups: [String] = [],
        difficulty: Difficulty = .beginner,
        instructions: [String]? = nil,
        videoUrl: String? = nil,
        imageUrl: String? = nil,
        isCustom: Bool = true,
        createdBy: String? = nil,
        isPublic: Bool = false
    ) async throws -> Exercise {
        let exercise = Exercise(
            name: name,
            description: description,
            category: category,
            equipment: equipment,
            primaryMuscleGroup: primaryMuscleGroup,
            secondaryMuscleGroups: secondaryMuscleGroups,
            difficulty: difficulty,
            instructions: instructions,
            videoUrl: videoUrl,
            imageUrl: imageUrl,
            isCustom: isCustom,
            createdBy: createdBy,
            isPublic: isPublic
        )
        
        try await exercise.save()
        return exercise
    }
    
    func update(
        name: String? = nil,
        description: String? = nil,
        category: String? = nil,
        equipment: String? = nil,
        primaryMuscleGroup: String? = nil,
        secondaryMuscleGroups: [String]? = nil,
        difficulty: Difficulty? = nil,
        instructions: [String]? = nil,
        videoUrl: String? = nil,
        imageUrl: String? = nil,
        isPublic: Bool? = nil
    ) async throws -> Exercise {
        if let name = name { self.name = name }
        if let description = description { self.description = description }
        if let category = category { self.category = category }
        if let equipment = equipment { self.equipment = equipment }
        if let primaryMuscleGroup = primaryMuscleGroup { self.primaryMuscleGroup = primaryMuscleGroup }
        if let secondaryMuscleGroups = secondaryMuscleGroups { self.secondaryMuscleGroups = secondaryMuscleGroups }
        if let difficulty = difficulty { self.difficulty = difficulty }
        if let instructions = instructions { self.instructions = instructions }
        if let videoUrl = videoUrl { self.videoUrl = videoUrl }
        if let imageUrl = imageUrl { self.imageUrl = imageUrl }
        if let isPublic = isPublic { self.isPublic = isPublic }
        
        self.updatedAt = Date().timeIntervalSince1970
        try await save()
        return self
    }
    
    // MARK: - Query Helpers
    
    static func findByName(_ name: String) async throws -> Exercise? {
        return try await database.collections.get(table: table)
            .query(where: ["name == ?", name])
            .fetchOne()
    }
    
    static func findByCategory(_ category: String) async throws -> [Exercise] {
        return try await database.collections.get(table: table)
            .query(where: ["category == ?", category])
            .fetchAll()
    }
    
    static func findByMuscleGroup(_ muscleGroup: String) async throws -> [Exercise] {
        return try await database.collections.get(table: table)
            .query(where: ["primary_muscle_group == ? OR ? IN secondary_muscle_groups", 
                          muscleGroup, muscleGroup])
            .fetchAll()
    }
    
    static func findByEquipment(_ equipment: String) async throws -> [Exercise] {
        return try await database.collections.get(table: table)
            .query(where: ["equipment == ?", equipment])
            .fetchAll()
    }
    
    static func search(query: String) async throws -> [Exercise] {
        return try await database.collections.get(table: table)
            .query(where: ["name CONTAINS ? OR description CONTAINS ?", query, query])
            .fetchAll()
    }
    
    // MARK: - Relationships Helpers
    
    func getTemplateExercises() async throws -> [WorkoutTemplateExercise] {
        return try await templateExercises.fetch()
    }
    
    func getExerciseLogs() async throws -> [ClientExerciseLog] {
        return try await exerciseLogs.fetch()
    }
    
    // MARK: - Hashable & Equatable
    
    static func == (lhs: Exercise, rhs: Exercise) -> Bool {
        return lhs.id == rhs.id
    }
    
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
    
    // MARK: - Preview Helpers
    
    static var preview: Exercise {
        return Exercise(
            name: "Barbell Bench Press",
            description: "A compound exercise that works the chest, shoulders, and triceps.",
            category: "Strength",
            equipment: "Barbell",
            primaryMuscleGroup: "Chest",
            secondaryMuscleGroups: ["Shoulders", "Triceps"],
            difficulty: .intermediate,
            instructions: [
                "Lie on a flat bench with your eyes under the bar.",
                "Grip the bar with hands slightly wider than shoulder-width.",
                "Unrack the bar and lower it to your mid-chest.",
                "Press the bar back up to the starting position."
            ],
            videoUrl: "https://example.com/bench-press",
            imageUrl: "bench_press",
            isCustom: false,
            isPublic: true
        )
    }
}

// MARK: - Exercise Categories

extension Exercise {
    static let categories = [
        "Chest", "Back", "Shoulders", "Arms", "Legs",
        "Core", "Cardio", "Full Body", "Warm-up", "Stretching"
    ]
    
    static let muscleGroups = [
        "Chest": ["Upper Chest", "Middle Chest", "Lower Chest"],
        "Back": ["Upper Back", "Lats", "Lower Back", "Traps"],
        "Shoulders": ["Front Delts", "Side Delts", "Rear Delts"],
        "Arms": ["Biceps", "Triceps", "Forearms"],
        "Legs": ["Quads", "Hamstrings", "Glutes", "Calves"],
        "Core": ["Upper Abs", "Lower Abs", "Obliques", "Erector Spinae"]
    ]
    
    static let equipmentTypes = [
        "Barbell", "Dumbbell", "Kettlebell", "Cable", "Machine",
        "Bodyweight", "Resistance Bands", "Medicine Ball", "TRX"
    ]
}

// MARK: - Exercise Presets

extension Exercise {
    static var defaultExercises: [Exercise] {
        [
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
            ),
            Exercise(
                name: "Pull-up",
                description: "A challenging upper body exercise that targets the back and biceps.",
                category: "Back",
                equipment: "Pull-up Bar",
                primaryMuscleGroup: "Back",
                secondaryMuscleGroups: ["Biceps", "Shoulders"],
                difficulty: .intermediate,
                isCustom: false,
                isPublic: true
            ),
            Exercise(
                name: "Bodyweight Squat",
                description: "A fundamental lower body exercise that targets the quads, hamstrings, and glutes.",
                category: "Legs",
                equipment: "Bodyweight",
                primaryMuscleGroup: "Quads",
                secondaryMuscleGroups: ["Hamstrings", "Glutes"],
                difficulty: .beginner,
                isCustom: false,
                isPublic: true
            )
        ]
    }
}
}
