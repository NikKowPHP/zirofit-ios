import SwiftUI

struct TextPathControls: View {
    @Binding var text: String
    @Binding var isOnPath: Bool
    @Binding var path: Path
    @Binding var isPathClosed: Bool
    @Binding var isFlipped: Bool
    @Binding var isUpsideDown: Bool
    @Binding var spacing: CGFloat
    @Binding var tracking: CGFloat
    
    @State private var showingPathEditor = false
    @State private var showingPresets = false
    @State private var selectedPreset: PathPreset = .circle
    
    private let spacingRange: ClosedRange<CGFloat> = -10...20
    private let trackingRange: ClosedRange<CGFloat> = -5...20
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Toggle for enabling/disabling text on path
            Toggle("Text on Path", isOn: $isOnPath)
                .font(.headline)
            
            if isOnPath {
                VStack(alignment: .leading, spacing: 12) {
                    // Path preset picker
                    HStack {
                        Text("Preset:")
                        
                        Picker("", selection: $selectedPreset) {
                            ForEach(PathPreset.allCases, id: \.self) { preset in
                                Text(preset.rawValue).tag(preset)
                            }
                        }
                        .pickerStyle(MenuPickerStyle())
                        .onChange(of: selectedPreset) { newValue in
                            updatePath(from: newValue)
                        }
                        
                        Spacer()
                        
                        // Edit path button
                        Button(action: { showingPathEditor = true }) {
                            Label("Edit", systemImage: "slider.horizontal.3")
                        }
                        .buttonStyle(.bordered)
                    }
                    
                    // Path options
                    VStack(spacing: 8) {
                        Toggle("Closed Path", isOn: $isPathClosed)
                        
                        Toggle("Flip Direction", isOn: $isFlipped)
                        
                        Toggle("Upside Down", isOn: $isUpsideDown)
                    }
                    .padding(.leading, 8)
                    
                    // Spacing controls
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Character Spacing: \(Int(tracking))")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        
                        Slider(value: $tracking, in: trackingRange, step: 0.5) {
                            Text("Character Spacing")
                        } minimumValueLabel: {
                            Image(systemName: "textformat.size.smaller")
                        } maximumValueLabel: {
                            Image(systemName: "textformat.size.larger")
                        }
                        
                        Text("Path Spacing: \(Int(spacing))")
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .padding(.top, 4)
                        
                        Slider(value: $spacing, in: spacingRange, step: 1) {
                            Text("Path Spacing")
                        } minimumValueLabel: {
                            Image(systemName: "minus")
                        } maximumValueLabel: {
                            Image(systemName: "plus")
                        }
                    }
                    .padding(.leading, 8)
                    
                    // Preview area
                    ZStack {
                        // Background
                        RoundedRectangle(cornerRadius: 8)
                            .fill(Color(.systemGray6))
                            .frame(height: 100)
                        
                        // Preview path
                        path
                            .stroke(Color.accentColor.opacity(0.5), lineWidth: 1)
                            .padding(10)
                        
                        // Preview text on path
                        if !text.isEmpty {
                            TextOnPathView(
                                text: text,
                                font: .system(size: 16),
                                textColor: .accentColor,
                                path: path,
                                isClosed: isPathClosed,
                                spacing: spacing,
                                isFlipped: isFlipped,
                                isUpsideDown: isUpsideDown,
                                tracking: tracking
                            )
                            .padding(10)
                        } else {
                            Text("Preview")
                                .foregroundColor(.secondary)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 8)
                }
                .padding(.leading, 8)
                .padding(.top, 8)
                .transition(.opacity)
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(.secondarySystemBackground))
        )
        .sheet(isPresented: $showingPathEditor) {
            NavigationView {
                PathEditorView(path: $path, isClosed: $isPathClosed)
                    .navigationTitle("Edit Path")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Done") {
                                showingPathEditor = false
                            }
                        }
                    }
            }
        }
    }
    
    private func updatePath(from preset: PathPreset) {
        switch preset {
        case .line:
            path = Path { path in
                path.move(to: CGPoint(x: 0.1, y: 0.5))
                path.addLine(to: CGPoint(x: 0.9, y: 0.5))
            }
            isPathClosed = false
            
        case .arc:
            path = Path { path in
                path.addArc(
                    center: CGPoint(x: 0.5, y: 0.7),
                    radius: 0.4,
                    startAngle: .degrees(180),
                    endAngle: .degrees(0),
                    clockwise: true
                )
            }
            isPathClosed = false
            
        case .circle:
            path = Path { path in
                path.addEllipse(in: CGRect(x: 0.1, y: 0.1, width: 0.8, height: 0.8))
            }
            isPathClosed = true
            
        case .wave:
            path = Path { path in
                let amplitude: CGFloat = 0.1
                let frequency: CGFloat = 2 * .pi
                
                path.move(to: CGPoint(x: 0, y: 0.5))
                
                for x in stride(from: 0, through: 1, by: 0.05) {
                    let y = 0.5 + sin(x * frequency) * amplitude
                    path.addLine(to: CGPoint(x: x, y: y))
                }
            }
            isPathClosed = false
            
        case .zigzag:
            path = Path { path in
                path.move(to: CGPoint(x: 0, y: 0.3))
                path.addLine(to: CGPoint(x: 0.25, y: 0.7))
                path.addLine(to: CGPoint(x: 0.5, y: 0.3))
                path.addLine(to: CGPoint(x: 0.75, y: 0.7))
                path.addLine(to: CGPoint(x: 1, y: 0.3))
            }
            isPathClosed = false
        }
    }
}

// MARK: - Path Presets

enum PathPreset: String, CaseIterable {
    case line = "Line"
    case arc = "Arc"
    case circle = "Circle"
    case wave = "Wave"
    case zigzag = "Zigzag"
}

// MARK: - Path Editor View

struct PathEditorView: View {
    @Binding var path: Path
    @Binding var isClosed: Bool
    
    @State private var points: [CGPoint] = []
    @State private var selectedPointIndex: Int?
    @State private var isDragging = false
    
    private let gridSize: CGFloat = 20
    private let pointSize: CGFloat = 20
    
    var body: some View {
        VStack {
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
                    
                    // Path
                    path
                        .stroke(Color.accentColor, lineWidth: 2)
                    
                    // Points
                    ForEach(0..<points.count, id: \.self) { index in
                        let point = points[index]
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
                }
            }
            .aspectRatio(1, contentMode: .fit)
            .padding()
            
            // Controls
            VStack {
                Toggle("Closed Path", isOn: $isClosed)
                    .padding(.horizontal)
                    .onChange(of: isClosed) { _ in
                        updatePath()
                    }
                
                HStack {
                    Button(action: deleteSelectedPoint) {
                        Label("Delete Point", systemImage: "trash")
                            .frame(maxWidth: .infinity)
                    }
                    .disabled(selectedPointIndex == nil)
                    .buttonStyle(.bordered)
                    
                    Button(action: resetPath) {
                        Label("Reset", systemImage: "arrow.counterclockwise")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                }
                .padding()
            }
        }
        .onAppear {
            extractPoints()
            if points.isEmpty {
                resetPath()
            }
        }
    }
    
    private func extractPoints() {
        points.removeAll()
        
        path.forEach { element in
            switch element {
            case .move(to: let point):
                points.append(point)
            case .line(to: let point):
                points.append(point)
            case .curve(let to, _, _):
                points.append(to)
            case .quadCurve(let to, _):
                points.append(to)
            case .closeSubpath:
                break
            }
        }
    }
    
    private func updatePath() {
        guard !points.isEmpty else { return }
        
        var newPath = Path()
        
        if let firstPoint = points.first {
            newPath.move(to: firstPoint)
            
            for point in points.dropFirst() {
                newPath.addLine(to: point)
            }
            
            if isClosed {
                newPath.closeSubpath()
            }
        }
        
        path = newPath
    }
    
    private func updatePoint(at index: Int, with location: CGPoint, in size: CGSize) {
        guard index < points.count else { return }
        
        // Convert to normalized coordinates (0-1)
        let x = max(0, min(1, location.x / size.width))
        let y = max(0, min(1, location.y / size.height))
        
        points[index] = CGPoint(x: x, y: y)
        updatePath()
    }
    
    private func addPoint(at location: CGPoint, in size: CGSize) {
        // Convert to normalized coordinates (0-1)
        let x = max(0, min(1, location.x / size.width))
        let y = max(0, min(1, location.y / size.height))
        
        let newPoint = CGPoint(x: x, y: y)
        
        if points.isEmpty {
            points.append(newPoint)
        } else {
            let insertIndex = closestSegmentIndex(for: newPoint)
            points.insert(newPoint, at: insertIndex + 1)
        }
        
        updatePath()
    }
    
    private func deleteSelectedPoint() {
        if let index = selectedPointIndex, points.count > 2 {
            points.remove(at: index)
            selectedPointIndex = min(index, points.count - 1)
            updatePath()
        }
    }
    
    private func resetPath() {
        points = [
            CGPoint(x: 0.2, y: 0.5),
            CGPoint(x: 0.8, y: 0.5)
        ]
        isClosed = false
        updatePath()
    }
    
    private func closestSegmentIndex(for point: CGPoint) -> Int {
        guard points.count >= 2 else { return 0 }
        
        var closestIndex = 0
        var minDistance = CGFloat.greatestFiniteMagnitude
        
        for i in 0..<(points.count - 1) {
            let p1 = points[i]
            let p2 = points[i + 1]
            
            let distance = distanceFromPoint(point, toLineSegmentBetween: p1, and: p2)
            if distance < minDistance {
                minDistance = distance
                closestIndex = i
            }
        }
        
        // Check the segment from last to first if path is closed
        if isClosed && points.count > 2 {
            let p1 = points[points.count - 1]
            let p2 = points[0]
            
            let distance = distanceFromPoint(point, toLineSegmentBetween: p1, and: p2)
            if distance < minDistance {
                closestIndex = points.count - 1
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
}

// MARK: - Preview

struct TextPathControls_Previews: PreviewProvider {
    static var previews: some View {
        TextPathControls(
            text: .constant("Text on Path"),
            isOnPath: .constant(true),
            path: .constant(Path { path in
                path.addEllipse(in: CGRect(x: 0.1, y: 0.1, width: 0.8, height: 0.8))
            }),
            isPathClosed: .constant(true),
            isFlipped: .constant(false),
            isUpsideDown: .constant(false),
            spacing: .constant(0),
            tracking: .constant(0)
        )
        .padding()
        .previewLayout(.sizeThatFits)
    }
}
