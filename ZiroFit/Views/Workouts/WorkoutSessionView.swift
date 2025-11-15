import SwiftUI
import WatermelonDB

struct WorkoutSessionView: View {
    @StateObject private var viewModel: WorkoutSessionViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var showEditNotes = false
    @State private var showAddExercise = false
    @State private var showConfirmComplete = false
    
    init(session: WorkoutSession) {
        _viewModel = StateObject(wrappedValue: WorkoutSessionViewModel(session: session))
    }
    
    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                // Header with workout info
                headerView
                    .padding()
                
                // Stats cards
                statsView
                    .padding(.horizontal)
                    .padding(.bottom)
                
                // Exercise list
                exerciseListView
                    .padding(.horizontal)
                
                Spacer()
            }
            .background(Color(.systemGroupedBackground))
        }
        .navigationTitle(viewModel.session.workoutTemplate?.name ?? "Workout")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Menu {
                    if !viewModel.isCompleted {
                        Button(action: { showEditNotes = true }) {
                            Label("Edit Notes", systemImage: "pencil")
                        }
                        
                        Button(role: .destructive) {
                            showConfirmComplete = true
                        } label: {
                            Label("Complete Workout", systemImage: "checkmark.circle")
                        }
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
        }
        .alert("Complete Workout", isPresented: $showConfirmComplete) {
            Button("Cancel", role: .cancel) {}
            Button("Complete") {
                Task {
                    viewModel.isCompleted = true
                    if await viewModel.saveChanges() {
                        dismiss()
                    }
                }
            }
        } message: {
            Text("Are you sure you want to mark this workout as complete?")
        }
        .alert("Error", isPresented: .constant(viewModel.error != nil)) {
            Button("OK", role: .cancel) {
                viewModel.error = nil
            }
        } message: {
            Text(viewModel.error?.localizedDescription ?? "An unknown error occurred")
        }
        .sheet(isPresented: $showEditNotes) {
            NavigationView {
                EditWorkoutNotesView(viewModel: viewModel)
            }
        }
        .sheet(isPresented: $showAddExercise) {
            NavigationView {
                AddExerciseToWorkoutView(viewModel: viewModel)
            }
        }
        .task {
            await viewModel.loadData()
        }
    }
    
    // MARK: - Subviews
    
    private var headerView: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Workout name and status
            HStack {
                Text(viewModel.session.workoutTemplate?.name ?? "Workout")
                    .font(.title2)
                    .fontWeight(.bold)
                
                Spacer()
                
                // Status badge
                Text(viewModel.statusDisplayName.uppercased())
                    .font(.caption2)
                    .fontWeight(.semibold)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(viewModel.statusColor.opacity(0.2))
                    .foregroundColor(viewModel.statusColor)
                    .cornerRadius(8)
            }
            
            // Date and duration
            HStack(spacing: 16) {
                Label(viewModel.formattedDate, systemImage: "calendar")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                
                Label(viewModel.durationString, systemImage: "clock")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            
            // Notes
            if let notes = viewModel.session.notes, !notes.isEmpty {
                Text(notes)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(.secondarySystemGroupedBackground))
                    .cornerRadius(12)
                    .onTapGesture {
                        showEditNotes = true
                    }
            } else if !viewModel.isCompleted {
                Button(action: { showEditNotes = true }) {
                    HStack {
                        Image(systemName: "plus.circle.fill")
                            .foregroundColor(.blue)
                        Text("Add workout notes")
                            .foregroundColor(.blue)
                    }
                    .font(.subheadline)
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(.secondarySystemGroupedBackground))
                    .cornerRadius(12)
                }
            }
        }
    }
    
    private var statsView: some View {
        HStack(spacing: 16) {
            // Total exercises
            StatCard(
                value: "\(viewModel.exerciseLogs.count)",
                label: "Exercises",
                icon: "dumbbell.fill",
                color: .blue
            )
            
            // Total sets
            StatCard(
                value: "\(viewModel.exerciseLogs.reduce(0) { $0 + ($1.sets?.count ?? 0) })",
                label: "Total Sets",
                icon: "list.bullet",
                color: .orange
            )
            
            // Total volume
            StatCard(
                value: "\(viewModel.exerciseLogs.reduce(0) { $0 + $1.totalVolume })",
                label: "Total Volume (kg)",
                icon: "scalemass.fill",
                color: .green
            )
        }
    }
    
    private var exerciseListView: some View {
        VStack(spacing: 16) {
            // Section header
            HStack {
                Text("Exercises")
                    .font(.headline)
                
                Spacer()
                
                if !viewModel.isCompleted {
                    Button(action: { showAddExercise = true }) {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
                            .foregroundColor(.blue)
                    }
                }
            }
            .padding(.horizontal, 4)
            
            if viewModel.exerciseLogs.isEmpty {
                emptyExercisesView
            } else {
                ForEach(viewModel.exerciseLogs) { log in
                    NavigationLink(destination: ExerciseLogView(log: log)) {
                        ExerciseLogRow(log: log, isCompleted: viewModel.isCompleted)
                    }
                    .buttonStyle(PlainButtonStyle())
                    .contextMenu {
                        if !viewModel.isCompleted {
                            Button(role: .destructive) {
                                Task {
                                    await viewModel.deleteExerciseLog(log)
                                }
                            } label: {
                                Label("Remove Exercise", systemImage: "trash")
                            }
                        }
                    }
                }
                .onMove(perform: viewModel.move)
                .deleteDisabled(viewModel.isCompleted)
            }
        }
    }
    
    private var emptyExercisesView: some View {
        VStack(spacing: 12) {
            Image(systemName: "dumbbell")
                .font(.system(size: 40))
                .foregroundColor(.secondary)
                .opacity(0.5)
            
            Text("No Exercises Yet")
                .font(.headline)
            
            Text("Add exercises to track your workout")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
            
            if !viewModel.isCompleted {
                Button(action: { showAddExercise = true }) {
                    Label("Add Exercise", systemImage: "plus.circle.fill")
                        .font(.headline)
                        .padding()
                        .background(Color.blue)
                        .foregroundColor(.white)
                        .cornerRadius(10)
                }
                .padding(.top, 8)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(12)
    }
}

// MARK: - Subviews

struct ExerciseLogRow: View {
    let log: ClientExerciseLog
    let isCompleted: Bool
    @State private var exercise: Exercise?
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(exercise?.name ?? "Loading...")
                        .font(.headline)
                    
                    if let equipment = exercise?.equipment, !equipment.isEmpty {
                        Text(equipment)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                
                Spacer()
                
                if !isCompleted {
                    Image(systemName: "chevron.right")
                        .foregroundColor(.secondary)
                }
            }
            
            // Sets summary
            if let sets = log.sets, !sets.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(sets.prefix(3)) { set in
                        HStack {
                            Text("Set \(set.order)")
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .frame(width: 50, alignment: .leading)
                            
                            Text("\(set.weight, specifier: "%.1f") kg × \(set.reps ?? 0)" + (set.rpe ?? 0 > 0 ? " @\(set.rpe ?? 0) RPE" : ""))
                                .font(.subheadline)
                            
                            if !set.notes.isEmpty {
                                Spacer()
                                Image(systemName: "note.text")
                                    .foregroundColor(.secondary)
                                    .imageScale(.small)
                            }
                        }
                    }
                    
                    if sets.count > 3 {
                        Text("+\(sets.count - 3) more sets")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                .padding()
                .background(Color(.tertiarySystemGroupedBackground))
                .cornerRadius(8)
            } else if !isCompleted {
                Text("No sets added")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
                    .background(Color(.tertiarySystemGroupedBackground))
                    .cornerRadius(8)
            }
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(12)
        .task {
            exercise = try? await log.exercise.fetch()
        }
    }
}

// MARK: - Preview

struct WorkoutSessionView_Previews: PreviewProvider {
    static var previews: some View {
        let session = WorkoutSession(
            clientId: "client123",
            workoutTemplateId: "template123",
            status: "in_progress",
            startTime: Date(),
            endTime: nil,
            notes: "Focus on form and control. 60s rest between sets.",
            createdAt: Date().timeIntervalSince1970,
            updatedAt: Date().timeIntervalSince1970
        )
        
        return NavigationView {
            WorkoutSessionView(session: session)
        }
    }
}
