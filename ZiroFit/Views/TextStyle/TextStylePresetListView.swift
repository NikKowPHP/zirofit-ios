import SwiftUI

struct TextStylePresetListView: View {
    @StateObject private var viewModel = TextStylePresetViewModel()
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationView {
            content
                .navigationTitle("Text Styles")
                .toolbar {
                    ToolbarItem(placement: .navigationBarLeading) {
                        Button("Done") {
                            dismiss()
                        }
                    }
                    
                    ToolbarItem(placement: .navigationBarTrailing) {
                        Button(action: { viewModel.createNewPreset() }) {
                            Image(systemName: "plus")
                        }
                    }
                }
                .searchable(text: $viewModel.searchText, prompt: "Search presets...")
                .alert(item: $viewModel.alertItem) { alertItem in
                    Alert(
                        title: Text(alertItem.title),
                        message: Text(alertItem.message),
                        dismissButton: alertItem.dismissButton
                    )
                }
                .sheet(isPresented: $viewModel.isShowingNewPreset) {
                    newPresetSheet
                }
                .task {
                    await viewModel.loadPresets()
                }
        }
    }
    
    private var content: some View {
        Group {
            if viewModel.isLoading && viewModel.presets.isEmpty {
                ProgressView("Loading presets...")
            } else if viewModel.filteredPresets.isEmpty {
                emptyStateView
            } else {
                listView
            }
        }
    }
    
    private var listView: some View {
        List {
            if !viewModel.categories.isEmpty {
                Section(header: Text("Categories")) {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack {
                            categoryButton(category: nil, label: "All")
                            
                            ForEach(viewModel.categories, id: \.self) { category in
                                categoryButton(category: category, label: category)
                            }
                        }
                        .padding(.horizontal)
                    }
                }
            }
            
            Section(header: Text("Presets")) {
                ForEach(viewModel.filteredPresets) { preset in
                    presetRow(preset)
                        .swipeActions(edge: .trailing) {
                            Button(role: .destructive) {
                                Task { await viewModel.deletePreset(preset) }
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                            
                            Button {
                                Task { await viewModel.duplicatePreset(preset) }
                            } label: {
                                Label("Duplicate", systemImage: "doc.on.doc")
                            }
                            .tint(.blue)
                        }
                }
            }
        }
        .listStyle(.insetGrouped)
    }
    
    private func categoryButton(category: String?, label: String) -> some View {
        Button(action: {
            withAnimation {
                viewModel.selectedCategory = 
                    viewModel.selectedCategory == category ? nil : category
            }
        }) {
            Text(label)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(
                    viewModel.selectedCategory == category
                        ? Color.accentColor.opacity(0.2)
                        : Color.secondary.opacity(0.1)
                )
                .clipShape(Capsule())
                .foregroundColor(
                    viewModel.selectedCategory == category
                        ? .accentColor
                        : .primary
                )
        }
        .buttonStyle(.plain)
    }
    
    private func presetRow(_ preset: TextStylePreset) -> some View {
        Button(action: { viewModel.selectPreset(preset) }) {
            HStack {
                // Preview
                Text("Aa")
                    .font(.custom(preset.fontName, size: 20))
                    .foregroundColor(preset.textColor)
                    .padding(8)
                    .frame(width: 44, height: 44)
                    .background(preset.backgroundColor)
                    .cornerRadius(8)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(Color.secondary.opacity(0.3), lineWidth: 1)
                    )
                
                VStack(alignment: .leading) {
                    Text(preset.name)
                        .font(.headline)
                    
                    Text(preset.fontName)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                if viewModel.selectedPresetId == preset.id {
                    Image(systemName: "checkmark")
                        .foregroundColor(.accentColor)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
    
    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Image(systemName: "textformat")
                .font(.system(size: 48))
                .foregroundColor(.secondary)
            
            Text("No Presets Found")
                .font(.title2)
                .fontWeight(.medium)
            
            if !viewModel.searchText.isEmpty || viewModel.selectedCategory != nil {
                Text("No presets match your current filters.")
                    .foregroundColor(.secondary)
                
                Button("Clear Filters") {
                    withAnimation {
                        viewModel.searchText = ""
                        viewModel.selectedCategory = nil
                    }
                }
                .buttonStyle(.bordered)
            } else {
                Text("Create your first preset to get started.")
                    .foregroundColor(.secondary)
                
                Button("New Preset") {
                    viewModel.createNewPreset()
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .multilineTextAlignment(.center)
        .padding()
    }
    
    private var newPresetSheet: some View {
        NavigationView {
            Form {
                Section(header: Text("Preset Name")) {
                    TextField("Enter a name", text: $viewModel.newPresetName)
                        .textInputAutocapitalization(.words)
                        .submitLabel(.done)
                        .onSubmit {
                            Task { await viewModel.saveNewPreset() }
                        }
                }
                
                Section(footer: Text("You can customize all the style properties after creation.")) {
                    Button("Create Preset") {
                        Task { await viewModel.saveNewPreset() }
                    }
                    .disabled(viewModel.newPresetName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .navigationTitle("New Preset")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        viewModel.isShowingNewPreset = false
                    }
                }
            }
        }
    }
}

// MARK: - Preview

struct TextStylePresetListView_Previews: PreviewProvider {
    static var previews: some View {
        TextStylePresetListView()
            .previewDisplayName("With Presets")
        
        let emptyViewModel = TextStylePresetViewModel()
        emptyViewModel.presets = []
        return TextStylePresetListView(viewModel: emptyViewModel)
            .previewDisplayName("Empty State")
    }
}
