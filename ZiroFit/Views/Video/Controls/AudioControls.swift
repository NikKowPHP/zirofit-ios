import SwiftUI

struct AudioControls: View {
    @Binding var volume: Float
    @Binding var isMuted: Bool
    @Binding var showAudioPicker: Bool
    
    let onVolumeChange: (Float) -> Void
    let onMuteToggle: () -> Void
    
    @State private var isEditing = false
    @State private var audioTracks: [AudioTrack] = [
        AudioTrack(name: "Original Audio", isOriginal: true)
    ]
    
    var body: some View {
        VStack(spacing: 20) {
            // Volume controls
            VStack(spacing: 8) {
                HStack {
                    Button(action: toggleMute) {
                        Image(systemName: isMuted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                            .font(.title2)
                            .foregroundColor(isMuted ? .red : .primary)
                    }
                    .buttonStyle(.plain)
                    .frame(width: 44, height: 44)
                    
                    Slider(value: $volume, in: 0...1, step: 0.01) { editing in
                        isEditing = editing
                        if !editing {
                            onVolumeChange(volume)
                        }
                    }
                    .accentColor(.blue)
                    
                    Text("\(Int(volume * 100))%")
                        .font(.subheadline.monospacedDigit())
                        .frame(width: 50, alignment: .trailing)
                }
                
                // Volume indicator
                HStack(spacing: 2) {
                    ForEach(0..<10) { index in
                        Rectangle()
                            .fill(index < Int(volume * 10) ? 
                                  (isMuted ? Color.red : Color.blue) : 
                                    Color.gray.opacity(0.3))
                            .frame(width: 4, height: CGFloat(index + 2) * 2)
                    }
                }
                .frame(height: 20)
                .padding(.vertical, 4)
            }
            .padding(.horizontal)
            
            Divider()
                .padding(.vertical, 8)
            
            // Audio tracks
            VStack(alignment: .leading, spacing: 12) {
                Text("Audio Tracks")
                    .font(.subheadline.bold())
                    .padding(.horizontal)
                
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        // Add audio button
                        Button(action: { showAudioPicker = true }) {
                            VStack(spacing: 8) {
                                ZStack {
                                    Circle()
                                        .fill(Color.blue.opacity(0.2))
                                        .frame(width: 60, height: 60)
                                    
                                    Image(systemName: "plus")
                                        .font(.title2)
                                        .foregroundColor(.blue)
                                }
                                
                                Text("Add Audio")
                                    .font(.caption2)
                                    .lineLimit(1)
                                    .frame(width: 70)
                            }
                        }
                        
                        // Audio tracks list
                        ForEach(audioTracks) { track in
                            AudioTrackView(
                                track: track,
                                isMuted: isMuted && !track.isOriginal,
                                onMuteToggle: { onMuteToggle() },
                                onDelete: { removeTrack(track) }
                            )
                        }
                    }
                    .padding(.horizontal)
                }
                .frame(height: 100)
            }
            
            // Audio effects
            VStack(alignment: .leading, spacing: 12) {
                Text("Audio Effects")
                    .font(.subheadline.bold())
                    .padding(.horizontal)
                
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        AudioEffectButton(
                            icon: "waveform.path",
                            label: "Fade In",
                            isActive: false,
                            action: {}
                        )
                        
                        AudioEffectButton(
                            icon: "waveform.path",
                            label: "Fade Out",
                            isActive: false,
                            action: {}
                        )
                        
                        AudioEffectButton(
                            icon: "waveform.path.ecg",
                            label: "Echo",
                            isActive: false,
                            action: {}
                        )
                        
                        AudioEffectButton(
                            icon: "waveform.path.badge.plus",
                            label: "More...",
                            isActive: false,
                            action: {}
                        )
                    }
                    .padding(.horizontal)
                }
                .frame(height: 80)
            }
        }
    }
    
    private func toggleMute() {
        isMuted.toggle()
        onMuteToggle()
    }
    
    private func removeTrack(_ track: AudioTrack) {
        withAnimation {
            audioTracks.removeAll { $0.id == track.id }
        }
    }
}

// MARK: - Audio Track View

struct AudioTrackView: View {
    let track: AudioTrack
    let isMuted: Bool
    let onMuteToggle: () -> Void
    let onDelete: () -> Void
    
    var body: some View {
        VStack(spacing: 8) {
            ZStack(alignment: .topTrailing) {
                // Track thumbnail
                ZStack {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color.gray.opacity(0.2))
                        .frame(width: 60, height: 60)
                    
                    if track.isOriginal {
                        Image(systemName: "music.note")
                            .font(.title2)
                            .foregroundColor(.blue)
                    } else {
                        Image(systemName: "waveform")
                            .font(.title2)
                    }
                    
                    // Mute overlay
                    if isMuted {
                        RoundedRectangle(cornerRadius: 8)
                            .fill(Color.black.opacity(0.5))
                        
                        Image(systemName: "speaker.slash.fill")
                            .foregroundColor(.white)
                    }
                }
                .onTapGesture(perform: onMuteToggle)
                
                // Delete button (only for non-original tracks)
                if !track.isOriginal {
                    Button(action: onDelete) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 16))
                            .foregroundColor(.red)
                            .background(Color.white.clipShape(Circle()))
                            .offset(x: 6, y: -6)
                    }
                }
            }
            
            Text(track.name)
                .font(.caption2)
                .lineLimit(1)
                .frame(width: 70)
        }
    }
}

// MARK: - Audio Effect Button

struct AudioEffectButton: View {
    let icon: String
    let label: String
    let isActive: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                ZStack {
                    Circle()
                        .fill(isActive ? Color.blue.opacity(0.2) : Color.gray.opacity(0.1))
                        .frame(width: 50, height: 50)
                    
                    Image(systemName: icon)
                        .font(.system(size: 18))
                        .foregroundColor(isActive ? .blue : .primary)
                }
                
                Text(label)
                    .font(.caption2)
                    .foregroundColor(isActive ? .blue : .primary)
            }
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Models

struct AudioTrack: Identifiable {
    let id = UUID()
    let name: String
    let isOriginal: Bool
    var isMuted = false
}

// MARK: - Preview

struct AudioControls_Previews: PreviewProvider {
    static var previews: some View {
        AudioControls(
            volume: .constant(0.7),
            isMuted: .constant(false),
            showAudioPicker: .constant(false),
            onVolumeChange: { _ in },
            onMuteToggle: {}
        )
        .frame(height: 300)
    }
}
