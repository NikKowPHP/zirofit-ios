import Foundation
import WatermelonDB

class Database {
    static let shared = Database()
    
    static func setup(databasePath: String, schema: Schema, schemaVersion: Int) {
        // Create database directory if it doesn't exist
        let fileManager = FileManager.default
        let directory = URL(fileURLWithPath: databasePath).deletingLastPathComponent()
        try? fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
        
        // Initialize the database
        _ = DatabaseDriver(
            dbName: "zirofit",
            schema: schema,
            schemaVersion: schemaVersion,
            dbPath: databasePath
        )
    }
    
    // Define the database schema
    static var schema: Schema {
        return Schema(
            version: 1,
            tables: [
                // Users table
                Table(
                    name: "users",
                    columns: [
                        Column(name: "email", type: .string, isIndexed: true, isOptional: false),
                        Column(name: "first_name", type: .string, isOptional: true),
                        Column(name: "last_name", type: .string, isOptional: true),
                        Column(name: "role", type: .string, isOptional: false, defaultValue: .string("USER")),
                        Column(name: "created_at", type: .number, isIndexed: true),
                        Column(name: "updated_at", type: .number, isIndexed: true)
                    ],
                    primaryKey: "id"
                ),
                
                // Clients table
                Table(
                    name: "clients",
                    columns: [
                        Column(name: "user_id", type: .string, isIndexed: true, isOptional: false),
                        Column(name: "trainer_id", type: .string, isIndexed: true, isOptional: false),
                        Column(name: "notes", type: .string, isOptional: true),
                        Column(name: "status", type: .string, isOptional: false, defaultValue: .string("ACTIVE")),
                        Column(name: "created_at", type: .number, isIndexed: true),
                        Column(name: "updated_at", type: .number, isIndexed: true)
                    ],
                    primaryKey: "id",
                    foreignKeys: [
                        ForeignKey(column: "user_id", referencedTable: "users", onDelete: .cascade),
                        ForeignKey(column: "trainer_id", referencedTable: "users", onDelete: .cascade)
                    ]
                ),
                
                // Workout Sessions table
                Table(
                    name: "workout_sessions",
                    columns: [
                        Column(name: "client_id", type: .string, isIndexed: true, isOptional: false),
                        Column(name: "trainer_id", type: .string, isIndexed: true, isOptional: false),
                        Column(name: "workout_template_id", type: .string, isIndexed: true, isOptional: true),
                        Column(name: "status", type: .string, isOptional: false, defaultValue: .string("PLANNED")),
                        Column(name: "start_time", type: .number, isIndexed: true),
                        Column(name: "end_time", type: .number, isOptional: true),
                        Column(name: "notes", type: .string, isOptional: true),
                        Column(name: "created_at", type: .number, isIndexed: true),
                        Column(name: "updated_at", type: .number, isIndexed: true)
                    ],
                    primaryKey: "id",
                    foreignKeys: [
                        ForeignKey(column: "client_id", referencedTable: "users", onDelete: .cascade),
                        ForeignKey(column: "trainer_id", referencedTable: "users", onDelete: .cascade),
                        ForeignKey(column: "workout_template_id", referencedTable: "workout_templates", onDelete: .setNull)
                    ]
                ),
                
                // Workout Templates table
                Table(
                    name: "workout_templates",
                    columns: [
                        Column(name: "name", type: .string, isIndexed: true, isOptional: false),
                        Column(name: "description", type: .string, isOptional: true),
                        Column(name: "is_public", type: .boolean, isOptional: false, defaultValue: .boolean(false)),
                        Column(name: "created_by", type: .string, isIndexed: true, isOptional: false),
                        Column(name: "created_at", type: .number, isIndexed: true),
                        Column(name: "updated_at", type: .number, isIndexed: true)
                    ],
                    primaryKey: "id",
                    foreignKeys: [
                        ForeignKey(column: "created_by", referencedTable: "users", onDelete: .cascade)
                    ]
                ),
                
                // Exercises table
                Table(
                    name: "exercises",
                    columns: [
                        Column(name: "name", type: .string, isIndexed: true, isOptional: false),
                        Column(name: "description", type: .string, isOptional: true),
                        Column(name: "category", type: .string, isOptional: true),
                        Column(name: "equipment", type: .string, isOptional: true),
                        Column(name: "created_at", type: .number, isIndexed: true),
                        Column(name: "updated_at", type: .number, isIndexed: true)
                    ],
                    primaryKey: "id"
                ),
                
                // Workout Template Exercises join table
                Table(
                    name: "workout_template_exercises",
                    columns: [
                        Column(name: "workout_template_id", type: .string, isIndexed: true, isOptional: false),
                        Column(name: "exercise_id", type: .string, isIndexed: true, isOptional: false),
                        Column(name: "order_index", type: .number, isOptional: false, defaultValue: .number(0)),
                        Column(name: "sets", type: .number, isOptional: true),
                        Column(name: "repetitions", type: .string, isOptional: true),
                        Column(name: "rest_seconds", type: .number, isOptional: true),
                        Column(name: "notes", type: .string, isOptional: true)
                    ],
                    primaryKey: "id",
                    foreignKeys: [
                        ForeignKey(column: "workout_template_id", referencedTable: "workout_templates", onDelete: .cascade),
                        ForeignKey(column: "exercise_id", referencedTable: "exercises", onDelete: .cascade)
                    ]
                ),
                
                // Client Exercise Logs table
                Table(
                    name: "client_exercise_logs",
                    columns: [
                        Column(name: "workout_session_id", type: .string, isIndexed: true, isOptional: false),
                        Column(name: "exercise_id", type: .string, isIndexed: true, isOptional: false),
                        Column(name: "workout_template_exercise_id", type: .string, isIndexed: true, isOptional: true),
                        Column(name: "order_index", type: .number, isOptional: false, defaultValue: .number(0)),
                        Column(name: "sets_completed", type: .number, isOptional: false, defaultValue: .number(0)),
                        Column(name: "notes", type: .string, isOptional: true),
                        Column(name: "created_at", type: .number, isIndexed: true),
                        Column(name: "updated_at", type: .number, isIndexed: true)
                    ],
                    primaryKey: "id",
                    foreignKeys: [
                        ForeignKey(column: "workout_session_id", referencedTable: "workout_sessions", onDelete: .cascade),
                        ForeignKey(column: "exercise_id", referencedTable: "exercises", onDelete: .cascade),
                        ForeignKey(column: "workout_template_exercise_id", referencedTable: "workout_template_exercises", onDelete: .setNull)
                    ]
                ),
                
                // Exercise Sets table
                Table(
                    name: "exercise_sets",
                    columns: [
                        Column(name: "exercise_log_id", type: .string, isIndexed: true, isOptional: false),
                        Column(name: "set_number", type: .number, isIndexed: true, isOptional: false),
                        Column(name: "weight_kg", type: .number, isOptional: true),
                        Column(name: "reps", type: .number, isOptional: true),
                        Column(name: "rpe", type: .number, isOptional: true),
                        Column(name: "notes", type: .string, isOptional: true),
                        Column(name: "completed_at", type: .number, isOptional: true)
                    ],
                    primaryKey: "id",
                    foreignKeys: [
                        ForeignKey(column: "exercise_log_id", referencedTable: "client_exercise_logs", onDelete: .cascade)
                    ]
                ),
                
                // Client Measurements table
                Table(
                    name: "client_measurements",
                    columns: [
                        Column(name: "client_id", type: .string, isIndexed: true, isOptional: false),
                        Column(name: "measurement_type", type: .string, isIndexed: true, isOptional: false),
                        Column(name: "value", type: .number, isOptional: false),
                        Column(name: "unit", type: .string, isOptional: false, defaultValue: .string("kg")),
                        Column(name: "measured_at", type: .number, isIndexed: true, isOptional: false),
                        Column(name: "notes", type: .string, isOptional: true),
                        Column(name: "created_at", type: .number, isIndexed: true),
                        Column(name: "updated_at", type: .number, isIndexed: true)
                    ],
                    primaryKey: "id",
                    foreignKeys: [
                        ForeignKey(column: "client_id", referencedTable: "users", onDelete: .cascade)
                    ]
                ),
                
                // Bookings table
                Table(
                    name: "bookings",
                    columns: [
                        Column(name: "client_id", type: .string, isIndexed: true, isOptional: false),
                        Column(name: "trainer_id", type: .string, isIndexed: true, isOptional: false),
                        Column(name: "workout_session_id", type: .string, isIndexed: true, isOptional: true),
                        Column(name: "title", type: .string, isIndexed: true, isOptional: false),
                        Column(name: "description", type: .string, isOptional: true),
                        Column(name: "start_time", type: .number, isIndexed: true, isOptional: false),
                        Column(name: "end_time", type: .number, isIndexed: true, isOptional: false),
                        Column(name: "status", type: .string, isOptional: false, defaultValue: .string("SCHEDULED")),
                        Column(name: "location", type: .string, isOptional: true),
                        Column(name: "notes", type: .string, isOptional: true),
                        Column(name: "created_at", type: .number, isIndexed: true),
                        Column(name: "updated_at", type: .number, isIndexed: true)
                    ],
                    primaryKey: "id",
                    foreignKeys: [
                        ForeignKey(column: "client_id", referencedTable: "users", onDelete: .cascade),
                        ForeignKey(column: "trainer_id", referencedTable: "users", onDelete: .cascade),
                        ForeignKey(column: "workout_session_id", referencedTable: "workout_sessions", onDelete: .setNull)
                    ]
                )
            ]
        )
    }
}
