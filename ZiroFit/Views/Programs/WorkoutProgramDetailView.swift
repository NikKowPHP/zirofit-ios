import SwiftUI

struct WorkoutProgramDetailView: View {
    let program: WorkoutProgram
    @ObservedObject var viewModel: ProgramsViewModel
    
    var body: some View {
        List {
            if let description = program.description, !description.isEmpty {
                Section("Overview") {
                    Text(description)
                        .font(.body)
                        .foregroundColor(.secondary)
                        .padding(.vertical, 4)
                }
            }
            
            Section("Templates") {
                if programTemplates.isEmpty {
                    Text("No templates have been added yet.")
                        .foregroundColor(.secondary)
                } else {
                    ForEach(programTemplates) { template in
                        NavigationLink(destination: ProgramDetailView(template: template, viewModel: viewModel)) {
                            ProgramRow(template: template)
                        }
                    }
                }
            }
        }
        .navigationTitle(program.name)
        .navigationBarTitleDisplayMode(.inline)
    }
    
    private var programTemplates: [WorkoutTemplate] {
        viewModel.templates(for: program)
    }
}

