import SwiftUI
import LogicMasteringCore

struct ContentView: View {
    @StateObject private var viewModel = MasteringViewModel()
    @State private var selectedPreset: VocalPreset?
    @State private var isProcessing = false
    @State private var showingSettings = false
    @State private var processingProgress: Double = 0
    @State private var statusMessage = "Ready to master your tracks"
    
    var body: some View {
        VStack(spacing: 0) {
            headerView
            
            if viewModel.isLogicConnected {
                mainContent
            } else {
                connectionView
            }
            
            statusBar
        }
        .frame(minWidth: 800, minHeight: 600)
        .background(Color(NSColor.windowBackgroundColor))
        .onAppear {
            viewModel.checkLogicConnection()
        }
        .sheet(isPresented: $viewModel.showTrackAssignment) {
            TrackAssignmentView(viewModel: viewModel)
        }
    }
    
    private var headerView: some View {
        HStack {
            Image(systemName: "waveform.circle.fill")
                .font(.largeTitle)
                .foregroundColor(.accentColor)
            
            VStack(alignment: .leading, spacing: 4) {
                Text("Logic Mastering Tool")
                    .font(.title2)
                    .fontWeight(.semibold)
                
                Text(viewModel.projectName)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            Button(action: { showingSettings.toggle() }) {
                Image(systemName: "gearshape.fill")
                    .font(.title3)
            }
            .buttonStyle(.plain)
            .help("Settings")
        }
        .padding()
        .background(Color(NSColor.controlBackgroundColor))
    }
    
    private var mainContent: some View {
        HSplitView {
            presetList
                .frame(minWidth: 250, idealWidth: 300)
            
            VStack(spacing: 20) {
                trackAnalysis
                
                masteringControls
                
                Spacer()
            }
            .padding()
        }
    }
    
    private var connectionView: some View {
        VStack(spacing: 20) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 60))
                .foregroundColor(.orange)
            
            Text("Logic Pro X Not Detected")
                .font(.title)
                .fontWeight(.semibold)
            
            Text("Please open Logic Pro X with a project to begin mastering")
                .foregroundColor(.secondary)
            
            Button("Retry Connection") {
                viewModel.checkLogicConnection()
            }
            .controlSize(.large)
            .buttonStyle(.borderedProminent)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
    }
    
    private var presetList: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Presets")
                .font(.headline)
                .padding()
            
            Divider()
            
            ScrollView {
                VStack(alignment: .leading, spacing: 2) {
                    ForEach(VocalPreset.PresetCategory.allCases, id: \.self) { category in
                        Section {
                            ForEach(viewModel.getPresets(for: category)) { preset in
                                PresetRow(
                                    preset: preset,
                                    isSelected: selectedPreset?.id == preset.id,
                                    action: { selectedPreset = preset }
                                )
                            }
                        } header: {
                            Text(category.rawValue)
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .padding(.horizontal)
                                .padding(.top, 8)
                        }
                    }
                }
                .padding(.vertical, 4)
            }
        }
        .background(Color(NSColor.controlBackgroundColor))
    }
    
    private var trackAnalysis: some View {
        GroupBox("Track Analysis") {
            VStack(alignment: .leading, spacing: 12) {
                // Assign Tracks Button
                Button(action: {
                    viewModel.openTrackAssignment()
                }) {
                    HStack {
                        Image(systemName: "music.note.list")
                        Text("Assign Track Types")
                        Spacer()
                        Text("(\(viewModel.allTracks.count) tracks)")
                            .foregroundColor(.secondary)
                        Image(systemName: "chevron.right")
                            .font(.caption)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Color.blue.opacity(0.1))
                    .foregroundColor(.blue)
                    .cornerRadius(6)
                }
                .buttonStyle(PlainButtonStyle())
                
                Divider()
                
                HStack {
                    Label("Vocal Tracks", systemImage: "mic.fill")
                    Spacer()
                    Text("\(viewModel.vocalTracks.count) detected")
                        .foregroundColor(viewModel.vocalTracks.count > 0 ? .green : .secondary)
                }
                
                HStack {
                    Label("Beat Tracks", systemImage: "metronome.fill")
                    Spacer()
                    Text("\(viewModel.beatTracks.count) detected")
                        .foregroundColor(viewModel.beatTracks.count > 0 ? .blue : .secondary)
                }
                
                HStack {
                    Label("Current LUFS", systemImage: "waveform")
                    Spacer()
                    Text(String(format: "%.1f", viewModel.currentLUFS))
                        .foregroundColor(lufsColor)
                        .fontWeight(.medium)
                }
                
                HStack {
                    Label("Dynamic Range", systemImage: "chart.bar.fill")
                    Spacer()
                    Text(String(format: "%.1f dB", viewModel.dynamicRange))
                        .foregroundColor(.secondary)
                }
            }
            .padding()
        }
    }
    
    private var masteringControls: some View {
        VStack(spacing: 16) {
            GroupBox("Quick Actions") {
                VStack(spacing: 12) {
                    Button(action: performOnClickMastering) {
                        HStack {
                            Image(systemName: "sparkles")
                            Text("One-Click Master")
                            Spacer()
                            if let preset = selectedPreset {
                                Text(preset.name)
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                    .controlSize(.large)
                    .buttonStyle(.borderedProminent)
                    .disabled(selectedPreset == nil || isProcessing)
                    
                    HStack(spacing: 12) {
                        Button(action: viewModel.analyzeOnly) {
                            Label("Analyze", systemImage: "waveform.path.ecg")
                        }
                        .buttonStyle(.bordered)
                        .disabled(isProcessing)
                        
                        Button(action: viewModel.optimizeExisting) {
                            Label("Optimize", systemImage: "slider.horizontal.3")
                        }
                        .buttonStyle(.bordered)
                        .disabled(isProcessing)
                        
                        Button(action: viewModel.compareVersions) {
                            Label("A/B", systemImage: "arrow.left.arrow.right")
                        }
                        .buttonStyle(.bordered)
                        .disabled(!viewModel.hasProcessedVersion)
                    }
                }
                .padding()
            }
            
            if isProcessing {
                ProgressView(value: processingProgress) {
                    Text("Processing...")
                        .font(.caption)
                }
                .progressViewStyle(.linear)
            }
        }
    }
    
    private var statusBar: some View {
        HStack {
            Circle()
                .fill(viewModel.isLogicConnected ? Color.green : Color.red)
                .frame(width: 8, height: 8)
            
            Text(statusMessage)
                .font(.caption)
                .foregroundColor(.secondary)
            
            Spacer()
            
            if viewModel.hasProcessedVersion {
                Label("Processed", systemImage: "checkmark.circle.fill")
                    .font(.caption)
                    .foregroundColor(.green)
            }
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
        .background(Color(NSColor.controlBackgroundColor))
    }
    
    private var lufsColor: Color {
        if viewModel.currentLUFS > -10 {
            return .red
        } else if viewModel.currentLUFS > -14 {
            return .orange
        } else {
            return .green
        }
    }
    
    private func performOnClickMastering() {
        guard let preset = selectedPreset else { return }
        
        isProcessing = true
        statusMessage = "Analyzing tracks..."
        processingProgress = 0.2
        
        Task {
            await viewModel.applyMastering(preset: preset) { progress, status in
                DispatchQueue.main.async {
                    processingProgress = progress
                    statusMessage = status
                }
            }
            
            DispatchQueue.main.async {
                isProcessing = false
                statusMessage = "Mastering complete!"
                processingProgress = 1.0
                
                DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                    statusMessage = "Ready to master your tracks"
                    processingProgress = 0
                }
            }
        }
    }
}

struct PresetRow: View {
    let preset: VocalPreset
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(preset.name)
                        .font(.system(.body, design: .default))
                        .fontWeight(isSelected ? .medium : .regular)
                    
                    Text(preset.description)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
                
                Spacer()
                
                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.accentColor)
                }
            }
            .padding(.horizontal)
            .padding(.vertical, 8)
            .background(isSelected ? Color.accentColor.opacity(0.1) : Color.clear)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    ContentView()
}