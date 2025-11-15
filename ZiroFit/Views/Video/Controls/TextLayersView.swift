import SwiftUI

struct TextLayersView: View {
    @Binding var overlays: [TextOverlay]
    @Binding var selectedOverlay: TextOverlay?
    @Binding var groups: [TextGroup]
    @State private var showingNewGroup = false
    @State private var newGroupName = ""
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text("Layers")
                    .font(.headline)
                Spacer()
                
                Menu {
                    Button(action: { showingNewGroup = true }) {
                        Label("New Group", systemImage: "folder.badge.plus")
                    }
                    
                    Button(action: addNewOverlay) {
                        Label("Add Text", systemImage: "text.badge.plus")
                    }
                    
                    Divider()
                    
                    Button(action: duplicateSelected) {
                        Label("Duplicate", systemImage: "plus.square.on.square")
                    }
                    .disabled(selectedOverlay == nil)
                    
                    Button(role: .destructive, action: deleteSelected) {
                        Label("Delete", systemImage: "trash")
                    }
                    .disabled(selectedOverlay == nil)
                } label: {
                    Image(systemName: "plus")
                        .imageScale(.large)
                }
            }
            .padding()
            .background(Color(.systemGray6))
            
            // Layers list
            List(selection: $selectedOverlay?.id) {
                // Ungrouped items
                Section(header: Text("Ungrouped")) {
                    ForEach(overlays.filter { overlay in
                        !groups.contains { $0.overlayIDs.contains(overlay.id) }
                    }) { overlay in
                        LayerRow(overlay: overlay, isSelected: selectedOverlay?.id == overlay.id)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                selectedOverlay = overlay
                            }
                    }
                    .onMove(perform: moveOverlays)
                    .onDelete(perform: deleteOverlay)
                }
                
                // Groups
                ForEach($groups) { $group in
                    Section(header: GroupHeader(group: $group, onDelete: { deleteGroup(group) })) {
                        ForEach(group.overlayIDs.compactMap { id in
                            overlays.first { $0.id == id }
                        }) { overlay in
                            LayerRow(overlay: overlay, isSelected: selectedOverlay?.id == overlay.id)
                                .contentShape(Rectangle())
                                .onTapGesture {
                                    selectedOverlay = overlay
                                }
                        }
                        .onMove { indices, newOffset in
                            group.moveOverlays(from: indices, to: newOffset)
                        }
                        .onDelete { indices in
                            removeFromGroup(indices: indices, group: group)
                        }
                    }
                }
            }
            .listStyle(SidebarListStyle())
        }
        .alert("New Group", isPresented: $showingNewGroup) {
            TextField("Group Name", text: $newGroupName)
            Button("Create", action: createNewGroup)
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Enter a name for the new group")
        }
    }
    
    // MARK: - Private Methods
    
    private func addNewOverlay() {
        let newOverlay = TextOverlay.default()
        overlays.append(newOverlay)
        selectedOverlay = newOverlay
    }
    
    private func duplicateSelected() {
        guard let selected = selectedOverlay else { return }
        var newOverlay = selected
        newOverlay.id = UUID()
        newOverlay.position = CGSize(width: selected.position.width + 20, height: selected.position.height + 20)
        overlays.append(newOverlay)
        selectedOverlay = newOverlay
    }
    
    private func deleteSelected() {
        guard let selected = selectedOverlay else { return }
        if let index = overlays.firstIndex(where: { $0.id == selected.id }) {
            overlays.remove(at: index)
            selectedOverlay = overlays.first
            
            // Remove from all groups
            for i in groups.indices {
                groups[i].overlayIDs.removeAll { $0 == selected.id }
            }
            groups.removeAll { $0.overlayIDs.isEmpty }
        }
    }
    
    private func deleteOverlay(at offsets: IndexSet) {
        let idsToDelete = offsets.map { overlays[$0].id }
        overlays.remove(atOffsets: offsets)
        
        // Remove from all groups
        for id in idsToDelete {
            for i in groups.indices {
                groups[i].overlayIDs.removeAll { $0 == id }
            }
        }
        groups.removeAll { $0.overlayIDs.isEmpty }
        
        // Update selection if needed
        if let selectedId = selectedOverlay?.id, idsToDelete.contains(selectedId) {
            selectedOverlay = overlays.first
        }
    }
    
    private func moveOverlays(from source: IndexSet, to destination: Int) {
        overlays.move(fromOffsets: source, toOffset: destination)
    }
    
    private func createNewGroup() {
        guard !newGroupName.isEmpty else { return }
        let group = TextGroup(name: newGroupName, overlayIDs: [])
        groups.append(group)
        newGroupName = ""
    }
    
    private func deleteGroup(_ group: TextGroup) {
        groups.removeAll { $0.id == group.id }
    }
    
    private func removeFromGroup(indices: IndexSet, group: TextGroup) {
        guard let groupIndex = groups.firstIndex(where: { $0.id == group.id }) else { return }
        
        var updatedGroup = groups[groupIndex]
        let idsToRemove = indices.map { updatedGroup.overlayIDs[$0] }
        updatedGroup.overlayIDs.remove(atOffsets: indices)
        groups[groupIndex] = updatedGroup
        
        // If group is empty after removal, remove it
        if updatedGroup.overlayIDs.isEmpty {
            groups.remove(at: groupIndex)
        }
    }
}

// MARK: - Supporting Views

private struct LayerRow: View {
    let overlay: TextOverlay
    let isSelected: Bool
    
    var body: some View {
        HStack {
            Image(systemName: "textformat")
                .foregroundColor(isSelected ? .accentColor : .secondary)
            
            Text(overlay.text.isEmpty ? "Empty Text" : overlay.text)
                .lineLimit(1)
                .foregroundColor(isSelected ? .accentColor : .primary)
                .opacity(overlay.isVisible ? 1 : 0.5)
            
            Spacer()
            
            if !overlay.isVisible {
                Image(systemName: "eye.slash")
                    .foregroundColor(.secondary)
            }
        }
        .padding(.vertical, 4)
        .background(isSelected ? Color.accentColor.opacity(0.1) : Color.clear)
        .cornerRadius(4)
    }
}

private struct GroupHeader: View {
    @Binding var group: TextGroup
    let onDelete: () -> Void
    
    var body: some View {
        HStack {
            Image(systemName: group.isExpanded ? "folder.fill" : "folder")
            Text(group.name)
                .font(.subheadline)
                .bold()
            
            Spacer()
            
            Button(action: toggleGroup) {
                Image(systemName: group.isExpanded ? "chevron.down" : "chevron.right")
                    .contentShape(Rectangle())
            }
            .buttonStyle(PlainButtonStyle())
            
            Menu {
                Button(role: .destructive, action: onDelete) {
                    Label("Delete Group", systemImage: "trash")
                }
            } label: {
                Image(systemName: "ellipsis.circle")
                    .contentShape(Rectangle())
            }
            .buttonStyle(PlainButtonStyle())
        }
        .contentShape(Rectangle())
        .onTapGesture(perform: toggleGroup)
    }
    
    private func toggleGroup() {
        group.isExpanded.toggle()
    }
}

// MARK: - Data Models

struct TextGroup: Identifiable, Equatable {
    let id = UUID()
    var name: String
    var overlayIDs: [UUID]
    var isExpanded: Bool = true
    
    mutating func moveOverlays(from source: IndexSet, to destination: Int) {
        overlayIDs.move(fromOffsets: source, toOffset: destination)
    }
}

// MARK: - Preview

struct TextLayersView_Previews: PreviewProvider {
    static var previews: some View {
        let overlays = [
            TextOverlay.default(text: "Hello World"),
            TextOverlay.default(text: "Another Text")
        ]
        
        TextLayersView(
            overlays: .constant(overlays),
            selectedOverlay: .constant(overlays[0]),
            groups: .constant([
                TextGroup(name: "Intro", overlayIDs: [overlays[0].id])
            ])
        )
        .frame(width: 250, height: 400)
    }
}
