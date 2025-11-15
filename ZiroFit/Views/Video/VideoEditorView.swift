import SwiftUI
import AVKit
import PhotosUI
import Combine

struct VideoEditorView: View {
    @StateObject private var viewModel: VideoEditorViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var showingFilePicker = false
    @State private var showingSaveAlert = false
    @State private var saveSuccess = false
    @State private var errorMessage: String?
    
    // Editing states
    @State private var selectedTool: EditingTool = .trim
    @State private var showFilters = false
    @State private var showAudioControls = false
    @State private var showTextOverlays = false
    @State private var showExportOptions = false
    
    // Text overlay state
    @State private var textOverlays: [TextOverlay] = []
    @State private var selectedOverlay: TextOverlay?
    
    init(videoURL: URL? = nil) {
        _viewModel = StateObject(wrappedValue: VideoEditorViewModel(videoURL: videoURL))
    }
    
    var body: some View {
        ZStack {
            // Main content
            VStack(spacing: 0) {
                // Preview area
                previewView
                    .frame(height: 300)
                    .background(Color.black)
                
                // Timeline
                timelineView
                    .frame(height: 100)
                
                // Toolbar
                toolBar
                    .frame(height: 80)
                    .background(Color(.systemGray6))
                
                // Editing controls
                editingControls
                    .frame(height: 180)
                    .background(Color(.systemBackground))
                    .transition(.move(edge: .bottom))
            }
            .navigationTitle("Edit Video")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        viewModel.cancel()
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: {
                        showExportOptions = true
                    }) {
                        Text("Export")
                            .bold()
                    }
                    .disabled(!viewModel.isReadyToExport)
                }
            }
            .fileImporter(
                isPresented: $showingFilePicker,
                allowedContentTypes: [.movie, .mpeg4Movie, .quickTimeMovie],
                allowsMultipleSelection: false
            ) { result in
                handleFileSelection(result: result)
            }
            .alert("Export Options", isPresented: $showExportOptions) {
                Button("Save to Photos", action: saveToPhotos)
                Button("Save to Files", action: showDocumentPicker)
                Button("Cancel", role: .cancel) {}
            }
            .alert("Success", isPresented: $saveSuccess) {
                Button("Done", role: .cancel) {
                    dismiss()
                }
            } message: {
                Text("Your video has been saved successfully!")
            }
            .alert("Error", isPresented: .constant(errorMessage != nil)) {
                Button("OK", role: .cancel) {
                    errorMessage = nil
                }
            } message: {
                Text(errorMessage ?? "An unknown error occurred")
            }
            
            // Loading overlay
            if viewModel.isProcessing {
                ProcessingOverlay(progress: viewModel.progress, status: viewModel.statusMessage)
            }
        }
        .onAppear {
            viewModel.loadVideo()
        }
    }
    
    // MARK: - Subviews
    
    private var previewView: some View {
        Group {
            if let player = viewModel.player {
                ZStack {
                    VideoPlayer(player: player)
                        .onAppear {
                            player.play()
                            // Loop the video
                            NotificationCenter.default.addObserver(
                                forName: .AVPlayerItemDidPlayToEndTime,
                                object: player.currentItem,
                                queue: .main
                            ) { _ in
                                player.seek(to: .zero)
                                player.play()
                            }
                        }
                    
                    // Text overlays
                    ForEach($textOverlays) { $overlay in
                        Text(overlay.text)
                            .font(.custom(overlay.fontName, size: overlay.fontSize))
                            .foregroundColor(overlay.textColor)
                            .padding(8)
                            .background(overlay.backgroundColor)
                            .cornerRadius(8)
                            .offset(overlay.position)
                            .gesture(
                                DragGesture()
                                    .onChanged { value in
                                        overlay.position = value.translation
                                    }
                                    .onEnded { value in
                                        overlay.position = value.translation
                                    }
                            )
                            .onTapGesture {
                                selectedOverlay = overlay
                                selectedTool = .text
                            }
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .stroke(selectedOverlay?.id == overlay.id ? Color.blue : Color.clear, lineWidth: 2)
                            )
                            .animation(.easeInOut, value: overlay.position)
                    }
                }
            } else {
                VStack(spacing: 16) {
                    Image(systemName: "video")
                        .font(.system(size: 40))
                    Text("No video selected")
                    Button("Import Video") {
                        showingFilePicker = true
                    }
                    .buttonStyle(.borderedProminent)
                }
                .foregroundColor(.secondary)
            }
        }
    }
    
    private var timelineView: some View {
        ZStack {
            // Timeline background
            Color(.systemGray5)
            
            if let thumbnailImages = viewModel.thumbnailImages, !thumbnailImages.isEmpty {
                HStack(spacing: 0) {
                    ForEach(0..<thumbnailImages.count, id: \.self) { index in
                        if let image = thumbnailImages[index] {
                            Image(uiImage: image)
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                                .frame(width: 60, height: 60)
                                .clipped()
                        } else {
                            Color.gray
                                .frame(width: 60, height: 60)
                        }
                    }
                }
                .cornerRadius(8)
                .padding(.horizontal)
                
                // Trim handles
                if selectedTool == .trim {
                    TrimOverlay(
                        trimStart: $viewModel.trimStart,
                        trimEnd: $viewModel.trimEnd,
                        duration: viewModel.duration
                    )
                    .frame(height: 80)
                    .padding(.horizontal, 8)
                }
            } else {
                Text("No video loaded")
                    .foregroundColor(.secondary)
            }
        }
    }
    
    private var toolBar: some View {
        HStack(spacing: 20) {
            ForEach(EditingTool.allCases, id: \.self) { tool in
                Button(action: {
                    withAnimation {
                        if selectedTool == tool {
                            selectedTool = .none
                            selectedOverlay = nil
                        } else {
                            selectedTool = tool
                            showFilters = (tool == .filter)
                            showAudioControls = (tool == .audio)
                            showTextOverlays = (tool == .text)
                            
                            // Deselect overlay when switching tools
                            if tool != .text {
                                selectedOverlay = nil
                            }
                        }
                    }
                }) {
                    VStack {
                        Image(systemName: tool.iconName)
                            .font(.system(size: 24))
                        Text(tool.title)
                            .font(.caption)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(selectedTool == tool ? Color.blue.opacity(0.2) : Color.clear)
                    .cornerRadius(8)
                    }
                    .foregroundColor(selectedTool == tool ? .blue : .primary)
                }
            }
        }
        .padding(.horizontal)
    }
    
    @ViewBuilder
    private var editingControls: some View {
        VStack {
            if selectedTool == .trim {
                TrimControls(
                    trimStart: $viewModel.trimStart,
                    trimEnd: $viewModel.trimEnd,
                    duration: viewModel.duration,
                    onTrim: { start, end in
                        viewModel.trimVideo(start: start, end: end)
                    }
                )
            } else if selectedTool == .filter {
                FilterControls(
                    selectedFilter: $viewModel.selectedFilter,
                    filterIntensity: $viewModel.filterIntensity,
                    onApply: { filter, intensity in
                        viewModel.applyFilter(filter, intensity: intensity)
                    }
                )
            } else if selectedTool == .audio {
                AudioControls(
                    volume: $viewModel.volume,
                    isMuted: $viewModel.isMuted,
                    showAudioPicker: .constant(false),
                    onVolumeChange: { volume in
                        viewModel.setVolume(volume)
                    },
                    onMuteToggle: {
                        viewModel.toggleMute()
                    }
                )
            } else if selectedTool == .text {
                TextOverlayView(
                    overlays: $textOverlays,
                    selectedOverlay: $selectedOverlay
                )
                .onChange(of: textOverlays) { _ in
                    // Update the view model with the latest text overlays
                    viewModel.updateTextOverlays(textOverlays)
                }
            } else {
                Spacer()
                Text("Select a tool to start editing")
                    .foregroundColor(.secondary)
                Spacer()
            }
        }
    }
    
    // MARK: - Actions
    
    private func handleFileSelection(result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            if let url = urls.first {
                viewModel.loadVideo(from: url)
            }
        case .failure(let error):
            errorMessage = error.localizedDescription
        }
    }
    
    private func saveToPhotos() {
        Task {
            do {
                try await viewModel.exportVideo()
                saveSuccess = true
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }
    
    private func showDocumentPicker() {
        // Implementation for document picker
    }
}

// MARK: - Supporting Views

struct ProcessingOverlay: View {
    let progress: Double
    let status: String
    
    var body: some View {
        VStack(spacing: 16) {
            ProgressView(value: progress, total: 1.0)
                .progressViewStyle(CircularProgressViewStyle())
                .scaleEffect(1.5)
                .padding()
            
            Text(status)
                .font(.headline)
            
            Text("\(Int(progress * 100))%")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .padding()
        .background(Color(.systemBackground).opacity(0.9))
        .cornerRadius(16)
        .shadow(radius: 10)
    }
}

struct TrimOverlay: View {
    @Binding var trimStart: Double
    @Binding var trimEnd: Double
    let duration: Double
    
    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                // Background
                Rectangle()
                    .fill(Color.black.opacity(0.2))
                
                // Trim selection
                HStack(spacing: 0) {
                    // Left trim handle
                    Color.clear
                        .frame(width: trimHandleWidth)
                        .overlay(
                            RoundedRectangle(cornerRadius: 3)
                                .fill(Color.white)
                                .frame(width: 6)
                                .shadow(radius: 2),
                            alignment: .trailing
                        )
                        .gesture(
                            DragGesture()
                                .onChanged { value in
                                    let newStart = min(max(0, trimStart + value.translation.width / geometry.size.width), trimEnd - 0.1)
                                    trimStart = newStart
                                }
                        )
                    
                    // Middle (selected) area
                    Rectangle()
                        .fill(Color.blue.opacity(0.3))
                    
                    // Right trim handle
                    Color.clear
                        .frame(width: trimHandleWidth)
                        .overlay(
                            RoundedRectangle(cornerRadius: 3)
                                .fill(Color.white)
                                .frame(width: 6)
                                .shadow(radius: 2),
                            alignment: .leading
                        )
                        .gesture(
                            DragGesture()
                                .onChanged { value in
                                    let newEnd = max(min(1.0, trimEnd + value.translation.width / geometry.size.width), trimStart + 0.1)
                                    trimEnd = newEnd
                                }
                        )
                }
            }
        }
    }
    
    private let trimHandleWidth: CGFloat = 20
}

struct TextOverlayView: View {
    @Binding var overlays: [TextOverlay]
    @Binding var selectedOverlay: TextOverlay?
    
    var body: some View {
        // Text overlay editing controls
        VStack {
            // Add text overlay button
            Button("Add Text Overlay") {
                overlays.append(TextOverlay(text: "New Text", fontName: "Arial", fontSize: 24, textColor: .white, backgroundColor: .black, position: .zero))
                selectedOverlay = overlays.last
            }
            .padding()
            
            // Text overlay list
            List {
                ForEach(overlays.indices, id: \.self) { index in
                    let overlay = overlays[index]
                    HStack {
                        Text(overlay.text)
                        Spacer()
                        Button("Delete") {
                            overlays.remove(at: index)
                            if selectedOverlay?.id == overlay.id {
                                selectedOverlay = nil
                            }
                        }
                    }
                }
            }
        }
    }
}

// MARK: - Preview

struct VideoEditorView_Previews: PreviewProvider {
    static var previews: some View {
        NavigationView {
            VideoEditorView()
        }
    }
}

// MARK: - Enums

enum EditingTool: String, CaseIterable {
    case trim = "Trim"
    case filter = "Filter"
    case audio = "Audio"
    case text = "Text"
    case speed = "Speed"
    case none = ""
    
    var iconName: String {
        switch self {
        case .trim: return "scissors"
        case .filter: return "camera.filters"
        case .audio: return "speaker.wave.2"
        case .text: return "textformat"
        case .speed: return "speedometer"
        case .none: return ""
        }
    }
    
    var title: String {
        self.rawValue
    }
}
