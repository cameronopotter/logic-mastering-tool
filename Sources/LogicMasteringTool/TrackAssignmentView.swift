import SwiftUI
import LogicMasteringCore

struct TrackAssignmentView: View {
    @ObservedObject var viewModel: MasteringViewModel
    @Environment(\.presentationMode) var presentationMode
    
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            // Header
            HStack {
                VStack(alignment: .leading) {
                    Text("Track Assignment")
                        .font(.title)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                    
                    Text("Assign the correct type to each track in your project")
                        .font(.subheadline)
                        .foregroundColor(.gray)
                }
                
                Spacer()
                
                Button("Done") {
                    presentationMode.wrappedValue.dismiss()
                }
                .buttonStyle(PrimaryButtonStyle())
            }
            .padding(.horizontal)
            .padding(.top)
            
            // Track List
            ScrollView {
                LazyVStack(spacing: 12) {
                    ForEach(Array(viewModel.allTracks.enumerated()), id: \.offset) { index, track in
                        TrackAssignmentRow(
                            track: track,
                            trackIndex: index,
                            onTypeChanged: { newType in
                                viewModel.updateTrackType(trackIndex: index, newType: newType)
                            }
                        )
                    }
                }
                .padding(.horizontal)
            }
            
            // Summary
            VStack(alignment: .leading, spacing: 8) {
                Text("Assignment Summary")
                    .font(.headline)
                    .foregroundColor(.white)
                
                HStack {
                    Label("\(viewModel.vocalTracks.count) vocal tracks", systemImage: "mic")
                        .foregroundColor(.green)
                    
                    Spacer()
                    
                    Label("\(viewModel.beatTracks.count) beat tracks", systemImage: "waveform")
                        .foregroundColor(.blue)
                }
                .font(.subheadline)
            }
            .padding()
            .background(Color.gray.opacity(0.1))
            .cornerRadius(8)
            .padding(.horizontal)
            .padding(.bottom)
        }
        .background(Color.black.ignoresSafeArea())
    }
}

struct TrackAssignmentRow: View {
    let track: LogicProController.Track
    let trackIndex: Int
    let onTypeChanged: (LogicProController.TrackType) -> Void
    
    @State private var selectedType: LogicProController.TrackType
    
    init(track: LogicProController.Track, trackIndex: Int, onTypeChanged: @escaping (LogicProController.TrackType) -> Void) {
        self.track = track
        self.trackIndex = trackIndex
        self.onTypeChanged = onTypeChanged
        self._selectedType = State(initialValue: track.type)
    }
    
    var body: some View {
        HStack(spacing: 16) {
            // Track Info
            VStack(alignment: .leading, spacing: 4) {
                Text(track.name)
                    .font(.headline)
                    .foregroundColor(.white)
                
                Text("Track \(trackIndex + 1)")
                    .font(.caption)
                    .foregroundColor(.gray)
            }
            
            Spacer()
            
            // Type Selector
            Menu {
                Button("Vocal") {
                    selectedType = .vocal
                    onTypeChanged(.vocal)
                }
                
                Button("Beat/Drums") {
                    selectedType = .beat
                    onTypeChanged(.beat)
                }
                
                Button("Instrument") {
                    selectedType = .instrument
                    onTypeChanged(.instrument)
                }
                
                Button("Bus") {
                    selectedType = .bus
                    onTypeChanged(.bus)
                }
                
                Button("Aux") {
                    selectedType = .aux
                    onTypeChanged(.aux)
                }
            } label: {
                HStack {
                    Image(systemName: iconForType(selectedType))
                        .foregroundColor(colorForType(selectedType))
                    
                    Text(displayNameForType(selectedType))
                        .foregroundColor(.white)
                    
                    Image(systemName: "chevron.down")
                        .font(.caption)
                        .foregroundColor(.gray)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Color.gray.opacity(0.2))
                .cornerRadius(6)
            }
        }
        .padding()
        .background(Color.gray.opacity(0.1))
        .cornerRadius(8)
        .onChange(of: track.type) { newType in
            selectedType = newType
        }
    }
    
    private func iconForType(_ type: LogicProController.TrackType) -> String {
        switch type {
        case .vocal: return "mic"
        case .beat: return "waveform"
        case .instrument: return "music.note"
        case .bus: return "speaker.wave.2"
        case .aux: return "arrow.branch"
        }
    }
    
    private func colorForType(_ type: LogicProController.TrackType) -> Color {
        switch type {
        case .vocal: return .green
        case .beat: return .blue
        case .instrument: return .purple
        case .bus: return .orange
        case .aux: return .pink
        }
    }
    
    private func displayNameForType(_ type: LogicProController.TrackType) -> String {
        switch type {
        case .vocal: return "Vocal"
        case .beat: return "Beat/Drums"
        case .instrument: return "Instrument" 
        case .bus: return "Bus"
        case .aux: return "Aux"
        }
    }
}

struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(Color.blue)
            .foregroundColor(.white)
            .cornerRadius(6)
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
    }
}