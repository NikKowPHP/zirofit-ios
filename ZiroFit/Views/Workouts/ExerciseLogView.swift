import SwiftUI
import WatermelonDB

struct ExerciseLogView: View {
    @StateObject private var viewModel: ExerciseLogViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var showActionSheet = false
    @State private var showDeleteConfirmation = false
    @State private var setToDelete: ExerciseSet?
    
    init(log: ClientExerciseLog) {
        _viewModel = StateObject(wrappedValue: ExerciseLogViewModel(exerciseLog: log))
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Exercise header
            exerciseHeader
                .padding()
            
            // Stats summary
            statsView
                .padding(.horizontal)
                .padding(.bottom)
            
            // Quick add buttons
            quickAddButtons
                .padding(.horizontal)
                .padding(.bottom)
            
            // Sets list
            setsList
                .background(Color(.systemGroupedBackground))
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button(action: { viewModel.showAddSet = true }) {
                    Image(systemName: "plus.circle.fill")
                        .imageScale(.large)
                }
            }
        }
        .sheet(isPresented: $viewModel.showAddSet) {
            NavigationView {
                SetFormView(viewModel: viewModel)
            }
        }
        .alert("Error", isPresented: .constant(viewModel.error != nil)) {
            Button("OK", role: .cancel) {
                viewModel.error = nil
            }
        } message: {
            Text(viewModel.error?.localizedDescription ?? "An unknown error occurred")
        }
        .confirmationDialog("Delete Set", isPresented: $showDeleteConfirmation, titleVisibility: .visible) {
            Button("Delete", role: .destructive) {
                if let set = setToDelete {
                    viewModel.deleteSet(set)
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Are you sure you want to delete this set? This action cannot be undone.")
        }
        .task {
            viewModel.loadData()
        }
    }
    
    // MARK: - Subviews
    
    private var exerciseHeader: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(viewModel.exercise?.name ?? "Loading...")
                        .font(.title2)
                        .fontWeight(.bold)
                    
                    if let equipment = viewModel.exercise?.equipment, !equipment.isEmpty {
                        Text(equipment)
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                }
                
                Spacer()
                
                // Exercise image placeholder
                ZStack {
                    Circle()
                        .fill(Color.blue.opacity(0.1))
                        .frame(width: 60, height: 60)
                    
                    Image(systemName: "dumbbell")
                        .font(.title2)
                        .foregroundColor(.blue)
                }
            }
            
            // Exercise instructions
            if let instructions = viewModel.exercise?.instructions, !instructions.isEmpty {
                DisclosureGroup("Instructions") {
                    Text(instructions)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .padding(.top, 4)
                }
                .font(.subheadline)
            }
        }
    }
    
    private var statsView: some View {
        HStack(spacing: 16) {
            // Total volume
            StatCard(
                value: String(format: "%.0f", viewModel.totalVolume),
                label: "Volume (kg)",
                icon: "scalemass.fill",
                color: .blue
            )
            
            // Average intensity
            StatCard(
                value: String(format: "%.1f", viewModel.averageIntensity),
                label: "Avg. Intensity",
                icon: "gauge",
                color: .orange
            )
            
            // Suggested weight
            if let nextWeight = viewModel.suggestedNextWeight {
                StatCard(
                    value: String(format: "%.1f", nextWeight),
                    label: "Next Weight",
                    icon: "arrow.up.circle.fill",
                    color: .green
                )
            }
        }
    }
    
    private var quickAddButtons: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Quick Add")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .padding(.leading, 4)
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(viewModel.repRanges, id: \.self) { rep in
                        Button(action: {
                            if let weight = viewModel.suggestedNextWeight ?? 20.0 {
                                viewModel.quickAddSet(weight: weight, reps: Int(rep) ?? 8)
                            }
                        }) {
                            VStack(spacing: 4) {
                                Text("\(viewModel.suggestedNextWeight?.formatted() ?? "--") kg")
                                    .font(.caption)
                                    .fontWeight(.medium)
                                
                                Text("\(rep) reps")
                                    .font(.caption)
                                    .fontWeight(.semibold)
                            }
                            .frame(width: 80, height: 60)
                            .background(Color.blue.opacity(0.1))
                            .foregroundColor(.blue)
                            .cornerRadius(10)
                        }
                    }
                }
            }
        }
    }
    
    private var setsList: some View {
        List {
            Section(header: Text("Sets").font(.headline)) {
                ForEach(viewModel.sets) { set in
                    SetRow(set: set)
                        .contentShape(Rectangle())
                        .onTapGesture {
                            viewModel.prepareForEdit(set)
                        }
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            Button(role: .destructive) {
                                setToDelete = set
                                showDeleteConfirmation = true
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                            
                            Button {
                                viewModel.duplicateSet(set)
                            } label: {
                                Label("Duplicate", systemImage: "plus.square.on.square")
                            }
                            .tint(.blue)
                        }
                }
                .onMove { indices, newOffset in
                    // Handle reordering
                    viewModel.sets.move(fromOffsets: indices, toOffset: newOffset)
                    Task {
                        await viewModel.reorderSets()
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
    }
}

// MARK: - Subcomponents

private struct SetRow: View {
    let set: ExerciseSet
    
    var body: some View {
        HStack {
            // Set number
            Text("\(set.order)")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .frame(width: 24, alignment: .leading)
            
            // Set type indicator
            setTypeIndicator
                .frame(width: 4)
                .background(setTypeColor)
                .cornerRadius(2)
            
            // Weight and reps
            HStack(spacing: 4) {
                Text(String(format: "%.1f", set.weight))
                    .font(.body.monospacedDigit())
                    .frame(width: 50, alignment: .leading)
                
                Text("kg")
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                Text("×")
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 4)
                
                Text("\(set.reps ?? 0)")
                    .font(.body.monospacedDigit())
                    .frame(width: 30, alignment: .leading)
                
                Text((set.reps ?? 0) == 1 ? "rep" : "reps")
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                if let rpe = set.rpe, rpe > 0 {
                    Text("@\(rpe, specifier: "%.1f") RPE")
                        .font(.caption)
                        .padding(4)
                        .background(Color.blue.opacity(0.1))
                        .foregroundColor(.blue)
                        .cornerRadius(4)
                }
            }
            
            Spacer()
            
            // Notes indicator
            if let notes = set.notes, !notes.isEmpty {
                Image(systemName: "note.text")
                    .foregroundColor(.secondary)
                    .imageScale(.small)
            }
            
            // Set type label
            if set.type != .working {
                Text(set.type.rawValue.capitalized)
                    .font(.caption2)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(setTypeColor.opacity(0.2))
                    .foregroundColor(setTypeColor)
                    .cornerRadius(4)
            }
        }
        .padding(.vertical, 8)
    }
    
    private var setTypeIndicator: some View {
        switch set.type {
        case .warmup:
            return AnyView(Rectangle().fill(Color.blue))
        case .working:
            return AnyView(Rectangle().fill(Color.clear))
        case .dropset:
            return AnyView(Rectangle().fill(Color.purple))
        case .failure:
            return AnyView(Rectangle().fill(Color.red))
        }
    }
    
    private var setTypeColor: Color {
        switch set.type {
        case .warmup: return .blue
        case .working: return .primary
        case .dropset: return .purple
        case .failure: return .red
        }
    }
}

private struct SetFormView: View {
    @ObservedObject var viewModel: ExerciseLogViewModel
    @Environment(\.dismiss) private var dismiss
    
    var isEditing: Bool {
        viewModel.selectedSet != nil
    }
    
    var body: some View {
        Form {
            Section(header: Text("Set Details")) {
                HStack {
                    Text("Weight")
                    Spacer()
                    TextField("0.0", text: $viewModel.weight)
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                        .frame(width: 80)
                    Text("kg")
                }
                
                HStack {
                    Text("Reps")
                    Spacer()
                    TextField("0", text: $viewModel.reps)
                        .keyboardType(.numberPad)
                        .multilineTextAlignment(.trailing)
                        .frame(width: 80)
                    Text("reps")
                }
                
                VStack(alignment: .leading) {
                    HStack {
                        Text("RPE: \(Int(viewModel.rpe))")
                        Spacer()
                        Text(viewModel.rpe > 0 ? String(format: "%.1f", viewModel.rpe) : "N/A")
                    }
                    
                    Slider(value: $viewModel.rpe, in: 0...10, step: 0.5)
                }
                
                Picker("Set Type", selection: $viewModel.setType) {
                    ForEach(ExerciseSet.SetType.allCases, id: \.self) { type in
                        Text(type.rawValue.capitalized).tag(type)
                    }
                }
                
                VStack(alignment: .leading) {
                    Text("Notes")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    
                    TextEditor(text: $viewModel.notes)
                        .frame(minHeight: 80)
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(Color(.systemGray4), lineWidth: 1)
                        )
                }
                .padding(.vertical, 4)
            }
            
            if isEditing {
                Section {
                    Button(role: .destructive) {
                        if let set = viewModel.selectedSet {
                            viewModel.deleteSet(set)
                        }
                        dismiss()
                    } label: {
                        HStack {
                            Spacer()
                            Text("Delete Set")
                            Spacer()
                        }
                    }
                }
            }
        }
        .navigationTitle(isEditing ? "Edit Set" : "Add Set")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") {
                    dismiss()
                }
            }
            
            ToolbarItem(placement: .confirmationAction) {
                Button(isEditing ? "Save" : "Add") {
                    if isEditing {
                        viewModel.updateSelectedSet()
                    } else {
                        viewModel.addSet()
                    }
                    dismiss()
                }
                .disabled(viewModel.weight.isEmpty || viewModel.reps.isEmpty)
            }
        }
    }
}

// MARK: - Preview

struct ExerciseLogView_Previews: PreviewProvider {
    static var previews: some View {
        let log = ClientExerciseLog(
            clientId: "client123",
            sessionId: "session123",
            exerciseId: "exercise123",
            order: 1,
            notes: nil,
            createdAt: Date().timeIntervalSince1970,
            updatedAt: Date().timeIntervalSince1970
        )
        
        return NavigationView {
            ExerciseLogView(log: log)
        }
    }
}
