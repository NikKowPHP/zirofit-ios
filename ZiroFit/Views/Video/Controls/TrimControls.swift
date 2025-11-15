import SwiftUI

struct TrimControls: View {
    @Binding var trimStart: Double
    @Binding var trimEnd: Double
    let duration: Double
    let onTrim: (Double, Double) -> Void
    
    @State private var isTrimming = false
    @State private var startValue: Double = 0
    @State private var endValue: Double = 1.0
    
    var body: some View {
        VStack(spacing: 16) {
            // Time labels
            HStack {
                Text(formatTime(trimStart * duration))
                    .font(.caption.monospacedDigit())
                    .foregroundColor(.secondary)
                
                Spacer()
                
                Text(formatTime(duration * (trimEnd - trimStart)))
                    .font(.caption.monospacedDigit())
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 8)
                
                Spacer()
                
                Text(formatTime(trimEnd * duration))
                    .font(.caption.monospacedDigit())
                    .foregroundColor(.secondary)
            }
            
            // Trim slider
            RangeSlider(
                value: $trimStart,
                upperBound: $trimEnd,
                bounds: 0...1,
                step: 0.01
            ) { started in
                isTrimming = started
                if !started {
                    onTrim(trimStart, trimEnd)
                }
            }
            .frame(height: 40)
            .accentColor(.blue)
            
            // Action buttons
            HStack(spacing: 20) {
                Button(action: resetTrimming) {
                    Label("Reset", systemImage: "arrow.counterclockwise")
                        .font(.subheadline.bold())
                        .padding(.vertical, 8)
                        .padding(.horizontal, 16)
                        .background(Color.blue.opacity(0.2))
                        .cornerRadius(20)
                }
                
                Spacer()
                
                Button(action: {
                    onTrim(trimStart, trimEnd)
                }) {
                    Label("Apply", systemImage: "checkmark.circle.fill")
                        .font(.subheadline.bold())
                        .padding(.vertical, 8)
                        .padding(.horizontal: 24)
                        .background(Color.blue)
                        .foregroundColor(.white)
                        .cornerRadius(20)
                }
                .disabled(isTrimming)
                .opacity(isTrimming ? 0.6 : 1.0)
            }
        }
    }
    
    private func formatTime(_ time: Double) -> String {
        let minutes = Int(time) / 60
        let seconds = Int(time) % 60
        return String(format: "%d:%02d", minutes, seconds)
    }
    
    private func resetTrimming() {
        withAnimation {
            trimStart = 0
            trimEnd = 1.0
        }
        onTrim(0, 1.0)
    }
}

// MARK: - Range Slider

struct RangeSlider: View {
    @Binding var value: Double
    @Binding var upperBound: Double
    let bounds: ClosedRange<Double>
    let step: Double
    let onEditingChanged: (Bool) -> Void
    
    @State private var isDraggingLower = false
    @State private var isDraggingUpper = false
    
    private let thumbSize: CGFloat = 24
    private let trackHeight: CGFloat = 4
    
    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                // Background track
                Rectangle()
                    .fill(Color.gray.opacity(0.3))
                    .frame(height: trackHeight)
                    .cornerRadius(trackHeight / 2)
                
                // Selected range
                Rectangle()
                    .fill(Color.blue)
                    .frame(width: widthForRange(in: geometry.size.width), height: trackHeight)
                    .offset(x: positionForValue(value, in: geometry.size.width))
                    .animation(.easeInOut, value: value)
                    .animation(.easeInOut, value: upperBound)
                
                // Lower thumb
                Circle()
                    .fill(Color.white)
                    .frame(width: thumbSize, height: thumbSize)
                    .shadow(radius: 2)
                    .offset(x: positionForValue(value, in: geometry.size.width) - thumbSize / 2)
                    .gesture(
                        DragGesture()
                            .onChanged { gesture in
                                if !isDraggingLower {
                                    isDraggingLower = true
                                    onEditingChanged(true)
                                }
                                
                                let newValue = valueForPosition(gesture.location.x, in: geometry.size.width)
                                value = min(max(newValue, bounds.lowerBound), upperBound - 0.05)
                            }
                            .onEnded { _ in
                                isDraggingLower = false
                                onEditingChanged(false)
                            }
                    )
                
                // Upper thumb
                Circle()
                    .fill(Color.white)
                    .frame(width: thumbSize, height: thumbSize)
                    .shadow(radius: 2)
                    .offset(x: positionForValue(upperBound, in: geometry.size.width) - thumbSize / 2)
                    .gesture(
                        DragGesture()
                            .onChanged { gesture in
                                if !isDraggingUpper {
                                    isDraggingUpper = true
                                    onEditingChanged(true)
                                }
                                
                                let newValue = valueForPosition(gesture.location.x, in: geometry.size.width)
                                upperBound = max(min(newValue, bounds.upperBound), value + 0.05)
                            }
                            .onEnded { _ in
                                isDraggingUpper = false
                                onEditingChanged(false)
                            }
                    )
            }
            .frame(height: thumbSize)
        }
        .frame(height: thumbSize)
    }
    
    private func positionForValue(_ value: Double, in width: CGFloat) -> CGFloat {
        let range = bounds.upperBound - bounds.lowerBound
        let normalizedValue = (value - bounds.lowerBound) / range
        return normalizedValue * width
    }
    
    private func valueForPosition(_ position: CGFloat, in width: CGFloat) -> Double {
        let normalizedPosition = Double(position / width)
        let range = bounds.upperBound - bounds.lowerBound
        return (normalizedPosition * range) + bounds.lowerBound
    }
    
    private func widthForRange(in width: CGFloat) -> CGFloat {
        let range = upperBound - value
        let normalizedRange = range / (bounds.upperBound - bounds.lowerBound)
        return normalizedRange * width
    }
}

// MARK: - Preview

struct TrimControls_Previews: PreviewProvider {
    static var previews: some View {
        TrimControls(
            trimStart: .constant(0.2),
            trimEnd: .constant(0.8),
            duration: 60,
            onTrim: { _, _ in }
        )
        .padding()
    }
}
