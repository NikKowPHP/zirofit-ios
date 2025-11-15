import SwiftUI

struct TextAnimationControls: View {
    @Binding var animationType: AnimationType
    @Binding var animationDuration: Double
    @Binding var startTime: Double
    @Binding var endTime: Double
    @Binding var isVisible: Bool
    
    let totalDuration: Double
    
    @State private var showAdvanced = false
    @State private var easing: EasingType = .easeInOut
    
    var body: some View {
        VStack(spacing: 16) {
            // Animation type picker
            Picker("Animation", selection: $animationType) {
                ForEach(AnimationType.allCases, id: \.self) { type in
                    Text(type.rawValue.capitalized)
                        .tag(type)
                }
            }
            .pickerStyle(SegmentedPickerStyle())
            .padding(.bottom, 8)
            
            // Duration control
            VStack(alignment: .leading) {
                HStack {
                    Text("Duration: \(String(format: "%.1f", animationDuration))s")
                        .font(.caption)
                    Spacer()
                    Toggle("Visible", isOn: $isVisible)
                        .font(.caption)
                        .fixedSize()
                }
                
                Slider(value: $animationDuration, in: 0.1...5.0, step: 0.1)
            }
            
            // Timeline
            VStack(alignment: .leading) {
                Text("Timeline")
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                GeometryReader { geometry in
                    ZStack(alignment: .leading) {
                        // Background track
                        Rectangle()
                            .fill(Color.gray.opacity(0.2))
                            .frame(height: 4)
                            .cornerRadius(2)
                        
                        // Total duration indicator
                        Text(formatTime(totalDuration))
                            .font(.caption2)
                            .foregroundColor(.secondary)
                            .position(x: geometry.size.width - 20, y: 5)
                        
                        // Time markers
                        ForEach(0..<Int(ceil(totalDuration)), id: \.self) { second in
                            VStack {
                                Rectangle()
                                    .fill(Color.gray.opacity(0.5))
                                    .frame(width: 1, height: 8)
                                Text("\(second)s")
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                            }
                            .position(x: CGFloat(second) / CGFloat(ceil(totalDuration)) * geometry.size.width, y: 15)
                        }
                        
                        // Visibility range
                        Rectangle()
                            .fill(isVisible ? Color.blue.opacity(0.3) : Color.gray.opacity(0.3))
                            .frame(width: (endTime - startTime) * geometry.size.width / CGFloat(totalDuration), height: 20)
                            .offset(x: startTime * geometry.size.width / CGFloat(totalDuration))
                            .cornerRadius(4)
                            .overlay(
                                RoundedRectangle(cornerRadius: 4)
                                    .stroke(Color.blue, lineWidth: 1)
                                    .opacity(isVisible ? 1 : 0.5)
                            )
                            .gesture(
                                DragGesture()
                                    .onChanged { value in
                                        let newStart = max(0, min(value.location.x / geometry.size.width * totalDuration, endTime - 0.5))
                                        startTime = newStart
                                    }
                            )
                        
                        // Start handle
                        Circle()
                            .fill(Color.blue)
                            .frame(width: 16, height: 16)
                            .position(x: startTime * geometry.size.width / CGFloat(totalDuration), y: 10)
                            .gesture(
                                DragGesture()
                                    .onChanged { value in
                                        let newStart = max(0, min(value.location.x / geometry.size.width * totalDuration, endTime - 0.5))
                                        startTime = newStart
                                    }
                            )
                        
                        // End handle
                        Circle()
                            .fill(Color.blue)
                            .frame(width: 16, height: 16)
                            .position(x: endTime * geometry.size.width / CGFloat(totalDuration), y: 10)
                            .gesture(
                                DragGesture()
                                    .onChanged { value in
                                        let newEnd = min(max(value.location.x / geometry.size.width * totalDuration, startTime + 0.5), totalDuration)
                                        endTime = newEnd
                                    }
                            )
                    }
                }
                .frame(height: 40)
                
                HStack {
                    Text(formatTime(startTime))
                        .font(.caption2)
                        .frame(width: 40, alignment: .leading)
                    
                    Spacer()
                    
                    Text("Duration: \(formatTime(endTime - startTime))")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                    
                    Spacer()
                    
                    Text(formatTime(endTime))
                        .font(.caption2)
                        .frame(width: 40, alignment: .trailing)
                }
            }
            
            // Advanced options
            Button(action: { withAnimation { showAdvanced.toggle() } }) {
                HStack {
                    Text("Advanced")
                        .font(.caption)
                    Image(systemName: showAdvanced ? "chevron.up" : "chevron.down")
                        .font(.caption)
                }
                .foregroundColor(.blue)
            }
            .buttonStyle(.plain)
            
            if showAdvanced {
                VStack(spacing: 12) {
                    // Easing function
                    Picker("Easing", selection: $easing) {
                        ForEach(EasingType.allCases, id: \.self) { type in
                            Text(type.rawValue.capitalized)
                                .tag(type)
                        }
                    }
                    .pickerStyle(SegmentedPickerStyle())
                    
                    // Animation preview
                    Text("Preview")
                        .font(.headline)
                        .padding()
                        .background(
                            RoundedRectangle(cornerRadius: 8)
                                .fill(Color.blue.opacity(0.1))
                        )
                        .modifier(AnimationModifier(
                            type: animationType,
                            duration: animationDuration,
                            easing: easing,
                            isVisible: isVisible
                        ))
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .cornerRadius(12)
        .padding(.horizontal)
    }
    
    private func formatTime(_ time: Double) -> String {
        let minutes = Int(time) / 60
        let seconds = Int(time) % 60
        let milliseconds = Int((time - floor(time)) * 10)
        
        if minutes > 0 {
            return String(format: "%d:%02d.%d", minutes, seconds, milliseconds)
        } else {
            return String(format: "%d.%ds", seconds, milliseconds)
        }
    }
}

// MARK: - Animation Modifier

struct AnimationModifier: ViewModifier {
    let type: AnimationType
    let duration: Double
    let easing: EasingType
    let isVisible: Bool
    
    @State private var isAnimating = false
    
    func body(content: Content) -> some View {
        content
            .opacity(isVisible ? 1 : 0)
            .onAppear {
                if type != .none {
                    withAnimation(animation) {
                        isAnimating = true
                    }
                }
            }
            .onChange(of: type) { _ in resetAnimation() }
            .onChange(of: duration) { _ in resetAnimation() }
            .onChange(of: easing) { _ in resetAnimation() }
    }
    
    private var animation: Animation {
        let baseAnimation: Animation
        
        switch easing {
        case .linear:
            baseAnimation = .linear(duration: duration)
        case .easeIn:
            baseAnimation = .easeIn(duration: duration)
        case .easeOut:
            baseAnimation = .easeOut(duration: duration)
        case .easeInOut:
            baseAnimation = .easeInOut(duration: duration)
        case .spring:
            baseAnimation = .spring(response: 0.5, dampingFraction: 0.6)
        }
        
        return baseAnimation.repeatForever(autoreverses: type != .typewriter)
    }
    
    private func resetAnimation() {
        isAnimating = false
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            withAnimation(animation) {
                isAnimating = true
            }
        }
    }
}

// MARK: - Enums

enum AnimationType: String, CaseIterable {
    case none = "None"
    case fade = "Fade"
    case slide = "Slide"
    case bounce = "Bounce"
    case typewriter = "Typewriter"
    case rotate = "Rotate"
    case scale = "Scale"
}

enum EasingType: String, CaseIterable {
    case linear = "Linear"
    case easeIn = "Ease In"
    case easeOut = "Ease Out"
    case easeInOut = "Ease In Out"
    case spring = "Spring"
}

// MARK: - Preview

struct TextAnimationControls_Previews: PreviewProvider {
    static var previews: some View {
        TextAnimationControls(
            animationType: .constant(.fade),
            animationDuration: .constant(2.0),
            startTime: .constant(1.0),
            endTime: .constant(5.0),
            isVisible: .constant(true),
            totalDuration: 10.0
        )
        .previewLayout(.sizeThatFits)
        .padding()
    }
}
