import SwiftUI

struct TemplateExerciseRow: View {
    let templateExercise: WorkoutTemplateExercise
    @State private var exercise: Exercise?
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            // Order indicator
            Text("\(templateExercise.orderIndex + 1)")
                .font(.headline)
                .foregroundColor(.white)
                .frame(width: 28, height: 28)
                .background(Color.blue)
                .clipShape(Circle())
            
            // Exercise info
            VStack(alignment: .leading, spacing: 4) {
                Text(exercise?.name ?? "Loading...")
                    .font(.headline)
                
                HStack(spacing: 12) {
                    if let sets = templateExercise.sets {
                        Label("\(sets) sets", systemImage: "repeat")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    
                    if let reps = templateExercise.repetitions {
                        Label(reps, systemImage: "arrow.clockwise")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    
                    if let rest = templateExercise.restSeconds {
                        Label("\(rest)s rest", systemImage: "timer")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                
                if let notes = templateExercise.notes, !notes.isEmpty {
                    Text(notes)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(2)
                }
            }
            
            Spacer()
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
        .background(Color(.systemGray6))
        .cornerRadius(8)
        .task {
            exercise = try? await templateExercise.getExercise()
        }
    }
}

// MARK: - Preview

struct TemplateExerciseRow_Previews: PreviewProvider {
    static var previews: some View {
        TemplateExerciseRow(
            templateExercise: WorkoutTemplateExercise(
                workoutTemplateId: "template1",
                exerciseId: "exercise1",
                orderIndex: 0,
                sets: 3,
                repetitions: "8-10",
                restSeconds: 60,
                notes: "Focus on form"
            )
        )
        .padding()
    }
}

