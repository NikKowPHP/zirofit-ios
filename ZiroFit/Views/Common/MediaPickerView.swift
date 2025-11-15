import SwiftUI
import AVKit

struct MediaPickerView: View {
    @State private var selectedImage: UIImage?
    @State private var selectedVideoURL: URL?
    @State private var isImagePickerPresented = false
    @State private var isVideoPickerPresented = false
    @State private var isVideoPlayerPresented = false
    
    let onImageSelected: (UIImage) -> Void
    let onVideoSelected: (URL) -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Media")
                .font(.headline)
            
            HStack(spacing: 16) {
                // Image Picker Button
                Button(action: { isImagePickerPresented = true }) {
                    VStack {
                        Image(systemName: "photo")
                            .font(.title2)
                        Text("Add Image")
                            .font(.caption)
                    }
                    .frame(maxWidth: .infinity, minHeight: 80)
                    .background(Color(.systemGray6))
                    .cornerRadius(10)
                }
                .sheet(isPresented: $isImagePickerPresented) {
                    ImagePicker(image: $selectedImage)
                }
                
                // Video Picker Button
                Button(action: { isVideoPickerPresented = true }) {
                    VStack {
                        Image(systemName: "video")
                            .font(.title2)
                        Text("Add Video")
                            .font(.caption)
                    }
                    .frame(maxWidth: .infinity, minHeight: 80)
                    .background(Color(.systemGray6))
                    .cornerRadius(10)
                }
                .sheet(isPresented: $isVideoPickerPresented) {
                    VideoPicker(videoURL: $selectedVideoURL)
                }
                .sheet(isPresented: $isVideoPlayerPresented) {
                    if let url = selectedVideoURL {
                        VideoPlayer(player: AVPlayer(url: url))
                    }
                }
            }
            
            // Media Preview
            if selectedImage != nil || selectedVideoURL != nil {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Preview")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    
                    if let image = selectedImage {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFit()
                            .frame(height: 200)
                            .cornerRadius(8)
                            .overlay(
                                Button(action: { selectedImage = nil }) {
                                    Image(systemName: "xmark.circle.fill")
                                        .foregroundColor(.white)
                                        .background(Circle().fill(Color.black.opacity(0.7)))
                                }
                                .padding(8),
                                alignment: .topTrailing
                            )
                    } else if let videoURL = selectedVideoURL {
                        ZStack(alignment: .topTrailing) {
                            // Video thumbnail
                            VideoThumbnailView(videoURL: videoURL)
                                .frame(height: 200)
                                .cornerRadius(8)
                                .onTapGesture {
                                    isVideoPlayerPresented = true
                                }
                            
                            // Remove button
                            Button(action: { selectedVideoURL = nil }) {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundColor(.white)
                                    .background(Circle().fill(Color.black.opacity(0.7)))
                            }
                            .padding(8)
                        }
                    }
                }
            }
        }
        .onChange(of: selectedImage) { newValue in
            if let image = newValue {
                onImageSelected(image)
            }
        }
        .onChange(of: selectedVideoURL) { newValue in
            if let url = newValue {
                onVideoSelected(url)
            }
        }
    }
}

// MARK: - Video Thumbnail View

struct VideoThumbnailView: View {
    let videoURL: URL
    @State private var thumbnail: UIImage?
    
    var body: some View {
        Group {
            if let thumbnail = thumbnail {
                Image(uiImage: thumbnail)
                    .resizable()
                    .scaledToFill()
                    .overlay(
                        ZStack {
                            Color.black.opacity(0.3)
                            Image(systemName: "play.circle.fill")
                                .font(.system(size: 50))
                                .foregroundColor(.white)
                        }
                    )
            } else {
                Color.gray.opacity(0.3)
                    .overlay(ProgressView())
            }
        }
        .onAppear {
            generateThumbnail()
        }
    }
    
    private func generateThumbnail() {
        let asset = AVAsset(url: videoURL)
        let imageGenerator = AVAssetImageGenerator(asset: asset)
        imageGenerator.appliesPreferredTrackTransform = true
        
        let time = CMTime(seconds: 1, preferredTimescale: 1)
        
        Task {
            do {
                let cgImage = try await imageGenerator.image(at: time).image
                await MainActor.run {
                    self.thumbnail = UIImage(cgImage: cgImage)
                }
            } catch {
                print("Error generating thumbnail: \(error.localizedDescription)")
            }
        }
    }
}

// MARK: - Preview

#Preview {
    VStack {
        MediaPickerView(
            onImageSelected: { _ in },
            onVideoSelected: { _ in }
        )
        .padding()
    }
}
