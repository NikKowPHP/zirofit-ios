import SwiftUI

struct ProgramDetailView: View {
    let template: WorkoutTemplate
    @ObservedObject var viewModel: ProgramsViewModel
    @State private var templateExercises: [WorkoutTemplateExercise] = []
    @State private var isLoadingExercises = false
    @State private var showingStartWorkout = false
    @State private var startedSession: WorkoutSession?
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Header
                VStack(alignment: .leading, spacing: 8) {
                    Text(template.name)
                        .font(.largeTitle)
                        .fontWeight(.bold)
                    
                    if let description = template.description, !description.isEmpty {
                        Text(description)
                            .font(.body)
                            .foregroundColor(.secondary)
                    }
                    
                    HStack(spacing: 16) {
                        Label("\(templateExercises.count) exercises", systemImage: "dumbbell.fill")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        
                        if template.isPublic {
                            Label("Public", systemImage: "globe")
                                .font(.subheadline)
                                .foregroundColor(.blue)
                        }
                    }
                }
                .padding(.horizontal)
                
                Divider()
                
                // Exercises List
                if isLoadingExercises {
                    ProgressView("Loading exercises...")
                        .frame(maxWidth: .infinity)
                        .padding()
                } else if templateExercises.isEmpty {
                    Text("No exercises in this program")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .frame(maxWidth: .infinity)
                        .padding()
                } else {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Exercises")
                            .font(.headline)
                            .padding(.horizontal)
                        
                        ForEach(templateExercises.sorted(by: { $0.orderIndex < $1.orderIndex }), id: \.id) { templateExercise in
                            TemplateExerciseRow(templateExercise: templateExercise)
                        }
                    }
                }
            }
            .padding(.vertical)
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("Start Workout") {
                    showingStartWorkout = true
                }
                .disabled(templateExercises.isEmpty)
            }
        }
        .alert("Start Guided Workout", isPresented: $showingStartWorkout) {
            Button("Cancel", role: .cancel) {}
            Button("Start") {
                Task {
                    await startWorkout()
                }
            }
        } message: {
            Text("Start a new workout session using this program template?")
        }
        .background(
            Group {
                if let session = startedSession {
                    NavigationLink(
                        destination: WorkoutSessionView(session: session),
                        isActive: .constant(true)
                    ) {
                        EmptyView()
                    }
                }
            }
        )
        .task {
            await loadExercises()
        }
    }
    
    private func loadExercises() async {
        isLoadingExercises = true
        do {
            templateExercises = try await template.getTemplateExercises()
        } catch {
            print("Error loading exercises: \(error)")
        }
        isLoadingExercises = false
    }
    
    private func startWorkout() async {
        do {
            let session = try await viewModel.startGuidedWorkout(from: template)
            startedSession = session
        } catch {
            viewModel.error = error
        }
    }
}

// MARK: - Preview

struct ProgramDetailView_Previews: PreviewProvider {
    static var previews: some View {
        NavigationView {
            ProgramDetailView(
                template: WorkoutTemplate(
                    name: "Full Body Strength",
                    description: "A comprehensive full body workout",
                    isPublic: true,
                    createdBy: "user123"
                ),
                viewModel: ProgramsViewModel()
            )
        }
    }
}

