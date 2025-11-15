import SwiftUI

struct MotionPathEditor: View {
    @Binding var motionPath: MotionPath
    @State private var selectedPointIndex: Int?
    @State private var isDragging = false
    @State private var showPresets = false
    @State private var previewProgress: CGFloat = 0
    @State private var isPreviewing = false
    
    private let gridSize: CGFloat = 20
    private let pointSize: CGFloat = 20
    private let hitTestRadius: CGFloat = 15
    
    var body: some View {
        VStack(spacing: 16) {
            // Header with controls
            HStack {
                Text("Motion Path")
                    .font(.headline)
                
                Spacer()
                
                Button(action: { showPresets = true }) {
                    Label("Presets", systemImage: "list.bullet")
                }
                .buttonStyle(.bordered)
                
                Button(action: togglePreview) {
                    Label(isPreviewing ? "Stop" : "Preview", systemImage: isPreviewing ? "stop.fill" : "play.fill")
                }
                .buttonStyle(.borderedProminent)
                .disabled(motionPath.points.count < 2)
            }
            
            // Path editing canvas
            GeometryReader { geometry in
                ZStack {
                    // Grid background
                    Path { path in
                        let width = geometry.size.width
                        let height = geometry.size.height
                        
                        // Vertical lines
                        for x in stride(from: 0, through: width, by: gridSize) {
                            path.move(to: CGPoint(x: x, y: 0))
                            path.addLine(to: CGPoint(x: x, y: height))
                        }
                        
                        // Horizontal lines
                        for y in stride(from: 0, through: height, by: gridSize) {
                            path.move(to: CGPoint(x: 0, y: y))
                            path.addLine(to: CGPoint(x: width, y: y))
                        }
                    }
                    .stroke(Color.gray.opacity(0.3), lineWidth: 0.5)
                    
                    // Motion path
                    motionPath.path(in: CGRect(origin: .zero, size: geometry.size))
                        .stroke(Color.accentColor, lineWidth: 2)
                    
                    // Points
                    ForEach(0..<motionPath.points.count, id: \.self) { index in
                        let point = motionPath.points[index]
                        let x = point.x * geometry.size.width
                        let y = point.y * geometry.size.height
                        
                        Circle()
                            .fill(selectedPointIndex == index ? Color.accentColor : Color.white)
                            .frame(width: pointSize, height: pointSize)
                            .overlay(
                                Circle()
                                    .stroke(Color.accentColor, lineWidth: 2)
                            )
                            .position(x: x, y: y)
                            .gesture(
                                DragGesture(minimumDistance: 0)
                                    .onChanged { value in
                                        if selectedPointIndex == nil {
                                            selectedPointIndex = index
                                        }
                                        isDragging = true
                                        updatePoint(at: index, with: value.location, in: geometry.size)
                                    }
                                    .onEnded { _ in
                                        isDragging = false
                                    }
                            )
                            .onTapGesture {
                                selectedPointIndex = index
                            }
                            .zIndex(selectedPointIndex == index ? 1 : 0)
                    }
                    
                    // Add point gesture
                    Color.clear
                        .contentShape(Rectangle())
                        .gesture(
                            TapGesture()
                                .onEnded { value in
                                    addPoint(at: value.location, in: geometry.size)
                                }
                        )
                    
                    // Preview animation
                    if isPreviewing, motionPath.points.count > 1 {
                        let point = motionPath.point(at: previewProgress)
                        let x = point.x * geometry.size.width
                        let y = point.y * geometry.size.height
                        let angle = motionPath.autoOrient ? motionPath.angle(at: previewProgress) : .zero
                        
                        Circle()
                            .fill(Color.red)
                            .frame(width: 12, height: 12)
                            .position(x: x, y: y)
                            .rotationEffect(angle)
                    }
                }
            }
            .aspectRatio(1, contentMode: .fit)
            .background(Color(.systemGray6))
            .cornerRadius(8)
            .shadow(radius: 2)
            .onAppear {
                // Ensure we have at least 2 points for a valid path
                if motionPath.points.count < 2 {
                    motionPath.points = [
                        CGPoint(x: 0.2, y: 0.5),
                        CGPoint(x: 0.8, y: 0.5)
                    ]
                }
            }
            
            // Controls
            VStack(spacing: 16) {
                // Path properties
                Toggle("Closed Path", isOn: $motionPath.isClosed)
                
                Toggle("Auto-Orient", isOn: $motionPath.autoOrient)
                    .disabled(!motionPath.isClosed)
                
                Picker("Timing", selection: $motionPath.timingCurve) {
                    ForEach(TimingCurve.allCases, id: \.self) { curve in
                        Text(curve.displayName).tag(curve)
                    }
                }
                .pickerStyle(SegmentedPickerStyle())
                
                // Point controls
                if let selectedIndex = selectedPointIndex, selectedIndex < motionPath.points.count {
                    VStack(alignment: .leading) {
                        Text("Point \(selectedIndex + 1)")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        
                        HStack {
                            Button(action: { deletePoint(at: selectedIndex) }) {
                                Image(systemName: "trash")
                                    .foregroundColor(.red)
                            }
                            .buttonStyle(.bordered)
                            
                            Spacer()
                            
                            Button(action: { addPoint(after: selectedIndex) }) {
                                Image(systemName: "plus")
                            }
                            .buttonStyle(.bordered)
                        }
                    }
                    .padding()
                    .background(Color(.systemGray6))
                    .cornerRadius(8)
                }
            }
        }
        .padding()
        .onChange(of: isPreviewing) { newValue in
            if newValue {
                startPreviewAnimation()
            }
        }
        .sheet(isPresented: $showPresets) {
            MotionPathPresetsView(selectedPath: $motionPath, isPresented: $showPresets)
        }
    }
    
    // MARK: - Private Methods
    
    private func updatePoint(at index: Int, with location: CGPoint, in size: CGSize) {
        guard index < motionPath.points.count else { return }
        
        // Convert to normalized coordinates (0-1)
        let x = max(0, min(1, location.x / size.width))
        let y = max(0, min(1, location.y / size.height))
        
        motionPath.points[index] = CGPoint(x: x, y: y)
    }
    
    private func addPoint(at location: CGPoint, in size: CGSize) {
        // Convert to normalized coordinates (0-1)
        let x = max(0, min(1, location.x / size.width))
        let y = max(0, min(1, location.y / size.height))
        
        let newPoint = CGPoint(x: x, y: y)
        let insertIndex = closestSegmentIndex(for: newPoint)
        motionPath.points.insert(newPoint, at: insertIndex + 1)
        selectedPointIndex = insertIndex + 1
    }
    
    private func addPoint(after index: Int) {
        guard index >= 0, index < motionPath.points.count - 1 else { return }
        
        let p1 = motionPath.points[index]
        let p2 = motionPath.points[index + 1]
        let midPoint = CGPoint(x: (p1.x + p2.x) / 2, y: (p1.y + p2.y) / 2)
        
        motionPath.points.insert(midPoint, at: index + 1)
        selectedPointIndex = index + 1
    }
    
    private func deletePoint(at index: Int) {
        guard motionPath.points.count > 2 else { return }
        motionPath.points.remove(at: index)
        selectedPointIndex = min(index, motionPath.points.count - 1)
    }
    
    private func closestSegmentIndex(for point: CGPoint) -> Int {
        guard motionPath.points.count >= 2 else { return 0 }
        
        var closestIndex = 0
        var minDistance = CGFloat.greatestFiniteMagnitude
        
        for i in 0..<(motionPath.points.count - 1) {
            let p1 = motionPath.points[i]
            let p2 = motionPath.points[i + 1]
            
            let distance = distanceFromPoint(point, toLineSegmentBetween: p1, and: p2)
            if distance < minDistance {
                minDistance = distance
                closestIndex = i
            }
        }
        
        // Check the segment from last to first if path is closed
        if motionPath.isClosed && motionPath.points.count > 2 {
            let p1 = motionPath.points[motionPath.points.count - 1]
            let p2 = motionPath.points[0]
            
            let distance = distanceFromPoint(point, toLineSegmentBetween: p1, and: p2)
            if distance < minDistance {
                closestIndex = motionPath.points.count - 1
            }
        }
        
        return closestIndex
    }
    
    private func distanceFromPoint(_ point: CGPoint, toLineSegmentBetween p1: CGPoint, and p2: CGPoint) -> CGFloat {
        let lineLength = hypot(p2.x - p1.x, p2.y - p1.y)
        if lineLength == 0 { return hypot(point.x - p1.x, point.y - p1.y) }
        
        let t = max(0, min(1, ((point.x - p1.x) * (p2.x - p1.x) + (point.y - p1.y) * (p2.y - p1.y)) / (lineLength * lineLength)))
        
        let projectionX = p1.x + t * (p2.x - p1.x)
        let projectionY = p1.y + t * (p2.y - p1.y)
        
        return hypot(point.x - projectionX, point.y - projectionY)
    }
    
    private func togglePreview() {
        isPreviewing.toggle()
        if !isPreviewing {
            previewProgress = 0
        }
    }
    
    private func startPreviewAnimation() {
        guard isPreviewing else { return }
        
        withAnimation(.linear(duration: 3).repeatForever(autoreverses: false)) {
            previewProgress = 1
        }
        
        // Reset after animation completes
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
            if self.isPreviewing {
                self.previewProgress = 0
                self.startPreviewAnimation()
            }
        }
    }
}

// MARK: - Presets View

struct MotionPathPresetsView: View {
    @Binding var selectedPath: MotionPath
    @Binding var isPresented: Bool
    
    var body: some View {
        NavigationView {
            List {
                Section(header: Text("Presets")) {
                    ForEach(MotionPath.allPresets) { preset in
                        Button(action: {
                            selectedPath = preset
                            isPresented = false
                        }) {
                            HStack {
                                MotionPathPreview(path: preset)
                                    .frame(height: 100)
                                
                                VStack(alignment: .leading) {
                                    Text(preset.name)
                                        .font(.headline)
                                    Text("\(preset.points.count) points")
                                        .font(.subheadline)
                                        .foregroundColor(.secondary)
                                }
                                
                                Spacer()
                                
                                if preset.id == selectedPath.id {
                                    Image(systemName: "checkmark")
                                        .foregroundColor(.accentColor)
                                }
                            }
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                }
            }
            .navigationTitle("Motion Path Presets")
            .navigationBarItems(trailing: Button("Done") {
                isPresented = false
            })
        }
    }
}

// MARK: - Preview View

struct MotionPathPreview: View {
    let path: MotionPath
    @State private var progress: CGFloat = 0
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // Background
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color(.systemFill))
                
                // Grid
                Path { path in
                    let step = geometry.size.width / 4
                    for i in 0...4 {
                        let x = step * CGFloat(i)
                        path.move(to: CGPoint(x: x, y: 0))
                        path.addLine(to: CGPoint(x: x, y: geometry.size.height))
                        
                        let y = step * CGFloat(i)
                        path.move(to: CGPoint(x: 0, y: y))
                        path.addLine(to: CGPoint(x: geometry.size.width, y: y))
                    }
                }
                .stroke(Color.gray.opacity(0.3), lineWidth: 0.5)
                
                // Path
                path.path(in: CGRect(origin: .zero, size: geometry.size))
                    .stroke(Color.accentColor, lineWidth: 2)
                
                // Current position indicator
                if !path.points.isEmpty {
                    let point = path.point(at: progress)
                    let x = point.x * geometry.size.width
                    let y = point.y * geometry.size.height
                    
                    Circle()
                        .fill(Color.red)
                        .frame(width: 8, height: 8)
                        .position(x: x, y: y)
                }
            }
        }
        .onAppear {
            withAnimation(Animation.linear(duration: 2).repeatForever(autoreverses: false)) {
                progress = 1
            }
        }
    }
}

// MARK: - Preview

struct MotionPathEditor_Previews: PreviewProvider {
    static var previews: some View {
        MotionPathEditor(motionPath: .constant(MotionPath.line))
            .frame(height: 500)
            .previewLayout(.sizeThatFits)
    }
}
