import SwiftUI

struct LoadingSkeletonView: View {
    @State private var isAnimating = false
    
    let height: CGFloat
    let cornerRadius: CGFloat
    
    init(height: CGFloat = 20, cornerRadius: CGFloat = 8) {
        self.height = height
        self.cornerRadius = cornerRadius
    }
    
    var body: some View {
        Rectangle()
            .fill(
                LinearGradient(
                    gradient: Gradient(colors: [
                        Color(.systemGray5),
                        Color(.systemGray6),
                        Color(.systemGray5)
                    ]),
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            .frame(height: height)
            .cornerRadius(cornerRadius)
            .mask(
                Rectangle()
                    .fill(
                        LinearGradient(
                            gradient: Gradient(stops: [
                                .init(color: .clear, location: 0),
                                .init(color: .white, location: 0.3),
                                .init(color: .white, location: 0.7),
                                .init(color: .clear, location: 1)
                            ]),
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .offset(x: isAnimating ? 400 : -400)
            )
            .onAppear {
                withAnimation(
                    .linear(duration: 1.5)
                    .repeatForever(autoreverses: false)
                ) {
                    isAnimating = true
                }
            }
    }
}

struct SkeletonListRow: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            LoadingSkeletonView(height: 18, cornerRadius: 4)
                .frame(width: 200)
            
            LoadingSkeletonView(height: 14, cornerRadius: 4)
                .frame(width: 150)
        }
        .padding(.vertical, 8)
    }
}

struct SkeletonCardView: View {
    let height: CGFloat
    
    init(height: CGFloat = 120) {
        self.height = height
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            LoadingSkeletonView(height: 20, cornerRadius: 4)
                .frame(width: 180)
            
            LoadingSkeletonView(height: 16, cornerRadius: 4)
                .frame(width: 250)
            
            HStack(spacing: 12) {
                LoadingSkeletonView(height: 14, cornerRadius: 4)
                    .frame(width: 80)
                
                LoadingSkeletonView(height: 14, cornerRadius: 4)
                    .frame(width: 100)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(height: height)
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(12)
    }
}

struct LoadingSkeletonView_Previews: PreviewProvider {
    static var previews: some View {
        VStack(spacing: 20) {
            LoadingSkeletonView()
            
            SkeletonListRow()
            
            SkeletonCardView()
        }
        .padding()
    }
}

