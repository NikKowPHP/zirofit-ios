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
            version: 2,
            tables: [
                // Users table
                Table(
                    name: "users",
                    columns: [
                        Column(name: "email", type: .string, isIndexed: true, isOptional: false),
                        Column(name: "first_name", type: .string, isOptional: true),
                        Column(name: "last_name", type: .string, isOptional: true),
                        Column(name: "role", type: .string, isOptional: false, defaultValue: .string("USER")),
                        Column(name: "username", type: .string, isIndexed: true, isOptional: true),
                        Column(name: "tier", type: .string, isOptional: true, defaultValue: .string("FREE")),
                        Column(name: "stripe_customer_id", type: .string, isIndexed: true, isOptional: true),
                        Column(name: "stripe_subscription_id", type: .string, isIndexed: true, isOptional: true),
                        Column(name: "stripe_subscription_status", type: .string, isOptional: true),
                        Column(name: "stripe_connect_account_id", type: .string, isIndexed: true, isOptional: true),
                        Column(name: "weight_unit", type: .string, isOptional: false, defaultValue: .string("KG")),
                        Column(name: "push_tokens", type: .string, isOptional: true),
                        Column(name: "email_verified_at", type: .number, isOptional: true),
                        Column(name: "created_at", type: .number, isIndexed: true),
                        Column(name: "updated_at", type: .number, isIndexed: true)
                    ],
                    primaryKey: "id"
                ),
                
                // Clients table
                Table(
                    name: "clients",
                    columns: [
                        Column(name: "user_id", type: .string, isIndexed: true, isOptional: true),
                        Column(name: "trainer_id", type: .string, isIndexed: true, isOptional: false),
                        Column(name: "name", type: .string, isOptional: false),
                        Column(name: "email", type: .string, isIndexed: true, isOptional: true),
                        Column(name: "phone", type: .string, isOptional: true),
                        Column(name: "date_of_birth", type: .number, isOptional: true),
                        Column(name: "goals", type: .string, isOptional: true),
                        Column(name: "health_notes", type: .string, isOptional: true),
                        Column(name: "emergency_contact_name", type: .string, isOptional: true),
                        Column(name: "emergency_contact_phone", type: .string, isOptional: true),
                        Column(name: "status", type: .string, isOptional: false, defaultValue: .string("ACTIVE")),
                        Column(name: "notes", type: .string, isOptional: true),
                        Column(name: "created_at", type: .number, isIndexed: true),
                        Column(name: "updated_at", type: .number, isIndexed: true),
                        Column(name: "deleted_at", type: .number, isIndexed: true, isOptional: true)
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
                
                // Workout Programs table
                Table(
                    name: "workout_programs",
                    columns: [
                        Column(name: "name", type: .string, isIndexed: true, isOptional: false),
                        Column(name: "description", type: .string, isOptional: true),
                        Column(name: "trainer_id", type: .string, isIndexed: true, isOptional: true),
                        Column(name: "category", type: .string, isOptional: true),
                        Column(name: "created_at", type: .number, isIndexed: true),
                        Column(name: "updated_at", type: .number, isIndexed: true),
                        Column(name: "deleted_at", type: .number, isOptional: true)
                    ],
                    primaryKey: "id",
                    foreignKeys: [
                        ForeignKey(column: "trainer_id", referencedTable: "users", onDelete: .cascade)
                    ]
                ),
                
                // Workout Templates table
                Table(
                    name: "workout_templates",
                    columns: [
                        Column(name: "name", type: .string, isIndexed: true, isOptional: false),
                        Column(name: "description", type: .string, isOptional: true),
                        Column(name: "program_id", type: .string, isIndexed: true, isOptional: true),
                        Column(name: "is_public", type: .boolean, isOptional: false, defaultValue: .boolean(false)),
                        Column(name: "created_by", type: .string, isIndexed: true, isOptional: false),
                        Column(name: "order_index", type: .number, isOptional: true, defaultValue: .number(0)),
                        Column(name: "created_at", type: .number, isIndexed: true),
                        Column(name: "updated_at", type: .number, isIndexed: true),
                        Column(name: "deleted_at", type: .number, isOptional: true)
                    ],
                    primaryKey: "id",
                    foreignKeys: [
                        ForeignKey(column: "created_by", referencedTable: "users", onDelete: .cascade),
                        ForeignKey(column: "program_id", referencedTable: "workout_programs", onDelete: .setNull)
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
                        Column(name: "type", type: .string, isOptional: true),
                        Column(name: "sets", type: .number, isOptional: true),
                        Column(name: "repetitions", type: .string, isOptional: true),
                        Column(name: "target_rir", type: .number, isOptional: true),
                        Column(name: "duration_seconds", type: .number, isOptional: true),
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
                        Column(name: "client_id", type: .string, isIndexed: true, isOptional: true),
                        Column(name: "workout_session_id", type: .string, isIndexed: true, isOptional: false),
                        Column(name: "exercise_id", type: .string, isIndexed: true, isOptional: false),
                        Column(name: "workout_template_exercise_id", type: .string, isIndexed: true, isOptional: true),
                        Column(name: "order_index", type: .number, isOptional: false, defaultValue: .number(0)),
                        Column(name: "is_completed", type: .boolean, isOptional: true, defaultValue: .boolean(false)),
                        Column(name: "sets_completed", type: .number, isOptional: false, defaultValue: .number(0)),
                        Column(name: "superset_key", type: .string, isOptional: true),
                        Column(name: "order_in_superset", type: .number, isOptional: true),
                        Column(name: "sets_json", type: .string, isOptional: true),
                        Column(name: "notes", type: .string, isOptional: true),
                        Column(name: "created_at", type: .number, isIndexed: true),
                        Column(name: "updated_at", type: .number, isIndexed: true),
                        Column(name: "deleted_at", type: .number, isOptional: true)
                    ],
                    primaryKey: "id",
                    foreignKeys: [
                        ForeignKey(column: "client_id", referencedTable: "clients", onDelete: .cascade),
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
                        Column(name: "order_index", type: .number, isIndexed: true, isOptional: false, defaultValue: .number(1)),
                        Column(name: "weight_kg", type: .number, isOptional: true),
                        Column(name: "reps", type: .number, isOptional: true),
                        Column(name: "rpe", type: .number, isOptional: true),
                        Column(name: "set_type", type: .string, isOptional: true, defaultValue: .string("working")),
                        Column(name: "notes", type: .string, isOptional: true),
                        Column(name: "completed_at", type: .number, isOptional: true),
                        Column(name: "deleted_at", type: .number, isOptional: true)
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
                        Column(name: "measurement_date", type: .number, isIndexed: true, isOptional: false),
                        Column(name: "weight_kg", type: .number, isOptional: true),
                        Column(name: "body_fat_percentage", type: .number, isOptional: true),
                        Column(name: "notes", type: .string, isOptional: true),
                        Column(name: "custom_metrics", type: .string, isOptional: true),
                        Column(name: "created_at", type: .number, isIndexed: true),
                        Column(name: "updated_at", type: .number, isIndexed: true),
                        Column(name: "deleted_at", type: .number, isOptional: true)
                    ],
                    primaryKey: "id",
                    foreignKeys: [
                        ForeignKey(column: "client_id", referencedTable: "clients", onDelete: .cascade)
                    ]
                ),
                
                // Client progress photos table
                Table(
                    name: "client_progress_photos",
                    columns: [
                        Column(name: "client_id", type: .string, isIndexed: true, isOptional: false),
                        Column(name: "photo_date", type: .number, isIndexed: true, isOptional: false),
                        Column(name: "image_path", type: .string, isOptional: false),
                        Column(name: "caption", type: .string, isOptional: true),
                        Column(name: "created_at", type: .number, isIndexed: true),
                        Column(name: "updated_at", type: .number, isIndexed: true),
                        Column(name: "deleted_at", type: .number, isOptional: true)
                    ],
                    primaryKey: "id",
                    foreignKeys: [
                        ForeignKey(column: "client_id", referencedTable: "clients", onDelete: .cascade)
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
                ),
                
                // Pending operations table (for offline sync queue)
                Table(
                    name: "pending_operations",
                    columns: [
                        Column(name: "entity", type: .string, isIndexed: true, isOptional: false),
                        Column(name: "type", type: .string, isOptional: false),
                        Column(name: "data", type: .string, isOptional: false),
                        Column(name: "created_at", type: .number, isIndexed: true, isOptional: false)
                    ],
                    primaryKey: "id"
                )
            ]
        )
    }
}
