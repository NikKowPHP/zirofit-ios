import SwiftUI

struct ProgramsListView: View {
    @EnvironmentObject private var authService: AuthService
    @StateObject private var viewModel = ProgramsViewModel()
    @State private var searchText = ""
    
    var body: some View {
        NavigationView {
            Group {
                if viewModel.isLoading && viewModel.publicTemplates.isEmpty && viewModel.myTemplates.isEmpty {
                    ProgressView("Loading programs...")
                } else if viewModel.publicTemplates.isEmpty && viewModel.myTemplates.isEmpty {
                    emptyStateView
                } else {
                    programsListView
                }
            }
            .navigationTitle("Programs")
            .refreshable {
                await viewModel.refresh()
            }
            .searchable(text: $searchText, prompt: "Search programs")
            .alert("Error", isPresented: .constant(viewModel.error != nil), actions: {
                Button("OK", role: .cancel) {
                    viewModel.error = nil
                }
            }, message: {
                Text(viewModel.error?.localizedDescription ?? "")
            })
        }
        .task {
            await viewModel.setup(authService: authService)
        }
    }
    
    // MARK: - Subviews
    
    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Image(systemName: "figure.strengthtraining.traditional")
                .font(.system(size: 60))
                .foregroundColor(.secondary)
            
            Text("No Programs Available")
                .font(.title2)
                .fontWeight(.medium)
            
            Text("Workout programs will appear here once they're synced")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
        }
    }
    
    private var programsListView: some View {
        List {
            if viewModel.isLoading {
                Section {
                    ForEach(0..<4, id: \.self) { _ in
                        SkeletonCardView(height: 90)
                    }
                }
            } else {
                if !viewModel.programs.isEmpty {
                    Section("Programs") {
                        ForEach(viewModel.programs) { program in
                            NavigationLink(destination: WorkoutProgramDetailView(program: program, viewModel: viewModel)) {
                                ProgramCard(program: program, templateCount: viewModel.templates(for: program).count)
                            }
                        }
                    }
                }
                
                if !viewModel.myTemplates.isEmpty {
                    Section("My Programs") {
                        ForEach(filteredTemplates(viewModel.myTemplates)) { template in
                            NavigationLink(destination: ProgramDetailView(template: template, viewModel: viewModel)) {
                                ProgramRow(template: template)
                            }
                        }
                    }
                }
                
                if !viewModel.publicTemplates.isEmpty {
                    Section("Public Programs") {
                        ForEach(filteredTemplates(viewModel.publicTemplates)) { template in
                            NavigationLink(destination: ProgramDetailView(template: template, viewModel: viewModel)) {
                                ProgramRow(template: template)
                            }
                        }
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
    }
    
    private func filteredTemplates(_ templates: [WorkoutTemplate]) -> [WorkoutTemplate] {
        if searchText.isEmpty {
            return templates
        }
        return templates.filter { template in
            template.name.localizedCaseInsensitiveContains(searchText) ||
            (template.description?.localizedCaseInsensitiveContains(searchText) ?? false)
        }
    }
}

// MARK: - Program Row

struct ProgramRow: View {
    let template: WorkoutTemplate
    @State private var exerciseCount = 0
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(template.name)
                    .font(.headline)
                
                if let description = template.description, !description.isEmpty {
                    Text(description)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .lineLimit(2)
                }
                
                HStack(spacing: 16) {
                    Label("\(exerciseCount) exercises", systemImage: "dumbbell.fill")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    if template.isPublic {
                        Label("Public", systemImage: "globe")
                            .font(.caption)
                            .foregroundColor(.blue)
                    }
                }
            }
            
            Spacer()
            
            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(.vertical, 4)
        .task {
            // Load exercise count
            let exercises = try? await template.getTemplateExercises()
            exerciseCount = exercises?.count ?? 0
        }
    }
}

struct ProgramCard: View {
    let program: WorkoutProgram
    let templateCount: Int
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(program.name)
                    .font(.headline)
                Spacer()
                if let category = program.category, !category.isEmpty {
                    Text(category.uppercased())
                        .font(.caption)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.blue.opacity(0.15))
                        .cornerRadius(8)
                }
            }
            
            if let description = program.description, !description.isEmpty {
                Text(description)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .lineLimit(2)
            }
            
            Label("\(templateCount) templates", systemImage: "doc.on.doc.fill")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(.vertical, 8)
    }
}

// MARK: - Preview

struct ProgramsListView_Previews: PreviewProvider {
    static var previews: some View {
        ProgramsListView()
            .environmentObject(AuthService.shared)
    }
}

