import SwiftUI

struct FilterControls: View {
    @Binding var selectedFilter: VideoFilter
    @Binding var filterIntensity: Float
    let onApply: (VideoFilter, Float) -> Void
    
    @State private var currentIntensity: Float
    @State private var currentFilter: VideoFilter
    
    private let filters = VideoFilter.allCases.filter { $0 != .none }
    private let columns = [
        GridItem(.flexible()),
        GridItem(.flexible()),
        GridItem(.flexible())
    ]
    
    init(selectedFilter: Binding<VideoFilter>, filterIntensity: Binding<Float>, onApply: @escaping (VideoFilter, Float) -> Void) {
        self._selectedFilter = selectedFilter
        self._filterIntensity = filterIntensity
        self.onApply = onApply
        self._currentFilter = State(initialValue: selectedFilter.wrappedValue)
        self._currentIntensity = State(initialValue: filterIntensity.wrappedValue)
    }
    
    var body: some View {
        VStack(spacing: 20) {
            // Filter preview (simplified for this example)
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.gray.opacity(0.2))
                    .frame(height: 100)
                
                Text("Filter Preview")
                    .font(.headline)
                    .foregroundColor(.secondary)
            }
            .padding(.horizontal)
            
            // Filter intensity slider
            if currentFilter != .none {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Intensity: \(Int(currentIntensity * 100))%")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    
                    Slider(value: $currentIntensity, in: 0...1, step: 0.01) { editing in
                        if !editing {
                            filterIntensity = currentIntensity
                            onApply(currentFilter, currentIntensity)
                        }
                    }
                    .accentColor(.blue)
                }
                .padding(.horizontal)
            }
            
            // Filter grid
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    // None filter
                    FilterButton(
                        filter: .none,
                        isSelected: currentFilter == .none,
                        onSelect: { selectFilter(.none) }
                    )
                    
                    // Other filters
                    ForEach(filters) { filter in
                        FilterButton(
                            filter: filter,
                            isSelected: currentFilter == filter,
                            onSelect: { selectFilter(filter) }
                        )
                    }
                }
                .padding(.horizontal)
            }
            .frame(height: 100)
            
            // Apply button
            Button(action: applyFilter) {
                Text("Apply Filter")
                    .font(.subheadline.bold())
                    .foregroundColor(.white)
                    .padding(.vertical, 10)
                    .frame(maxWidth: .infinity)
                    .background(Color.blue)
                    .cornerRadius(10)
            }
            .padding(.horizontal)
            .padding(.top, 8)
            .disabled(currentFilter == selectedFilter && abs(currentIntensity - filterIntensity) < 0.01)
            .opacity((currentFilter == selectedFilter && abs(currentIntensity - filterIntensity) < 0.01) ? 0.6 : 1.0)
        }
    }
    
    private func selectFilter(_ filter: VideoFilter) {
        withAnimation {
            currentFilter = filter
            // Reset intensity when changing filters
            if filter != .none {
                currentIntensity = 0.7
            } else {
                currentIntensity = 0
            }
        }
    }
    
    private func applyFilter() {
        selectedFilter = currentFilter
        filterIntensity = currentIntensity
        onApply(currentFilter, currentIntensity)
    }
}

// MARK: - Filter Button

struct FilterButton: View {
    let filter: VideoFilter
    let isSelected: Bool
    let onSelect: () -> Void
    
    var body: some View {
        VStack(spacing: 8) {
            // Filter preview (simplified)
            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.gray.opacity(0.2))
                    .frame(width: 70, height: 70)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(isSelected ? Color.blue : Color.clear, lineWidth: 2)
                    )
                
                Image(systemName: iconName)
                    .font(.title2)
                    .foregroundColor(isSelected ? .blue : .primary)
            }
            
            Text(filter.rawValue)
                .font(.caption2)
                .lineLimit(1)
                .frame(width: 70)
        }
        .onTapGesture(perform: onSelect)
    }
    
    private var iconName: String {
        switch filter {
        case .none: return "xmark"
        case .sepia: return "sun.max.fill"
        case .vignette: return "circle.circle"
        case .bloom: return "sparkles"
        case .pixellate: return "square.grid.3x3"
        }
    }
}

// MARK: - Preview

struct FilterControls_Previews: PreviewProvider {
    static var previews: some View {
        FilterControls(
            selectedFilter: .constant(.none),
            filterIntensity: .constant(0.7),
            onApply: { _, _ in }
        )
        .frame(height: 300)
    }
}
