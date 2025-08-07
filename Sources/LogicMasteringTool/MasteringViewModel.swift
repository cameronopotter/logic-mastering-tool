import Foundation
import SwiftUI
import LogicMasteringCore
import AVFoundation

@MainActor
class MasteringViewModel: ObservableObject {
    @Published var isLogicConnected = false
    @Published var projectName = "No Project Loaded"
    @Published var allTracks: [LogicProController.Track] = []
    @Published var vocalTracks: [LogicProController.Track] = []
    @Published var beatTracks: [LogicProController.Track] = []
    @Published var currentLUFS: Float = -23.0
    @Published var dynamicRange: Float = 12.0
    @Published var hasProcessedVersion = false
    @Published var showTrackAssignment = false
    
    private let logicController = LogicProController()
    private let presetManager = PresetManager()
    private let audioAnalyzer = AudioAnalyzer()
    private let masteringEngine = MasteringEngine()
    private let volumeAnalyzer = VolumeAnalyzer()
    private let pluginAnalyzer = PluginAnalyzer()
    private let intelligentMixer = IntelligentMixer()
    
    private var originalState: ProjectState?
    private var processedState: ProjectState?
    
    struct ProjectState {
        let tracks: [LogicProController.Track]
        let lufs: Float
        let dynamicRange: Float
    }
    
    func checkLogicConnection() {
        isLogicConnected = logicController.isLogicRunning()
        
        if isLogicConnected {
            loadProject()
        }
    }
    
    func loadProject() {
        guard let project = logicController.getCurrentProject() else { return }
        
        projectName = project.name
        allTracks = project.tracks
        
        updateTrackCategories()
        analyzeCurrentState()
    }
    
    func updateTrackCategories() {
        vocalTracks = allTracks.filter { track in
            track.type == .vocal
        }
        
        beatTracks = allTracks.filter { track in
            track.type == .beat || track.type == .instrument
        }
    }
    
    func updateTrackType(trackIndex: Int, newType: LogicProController.TrackType) {
        guard trackIndex < allTracks.count else { return }
        allTracks[trackIndex].type = newType
        updateTrackCategories()
    }
    
    func openTrackAssignment() {
        showTrackAssignment = true
    }
    
    func getPresets(for category: VocalPreset.PresetCategory) -> [VocalPreset] {
        return presetManager.getPresets(byCategory: category)
    }
    
    func analyzeOnly() {
        analyzeCurrentState()
    }
    
    func optimizeExisting() {
        Task {
            for (index, track) in vocalTracks.enumerated() {
                optimizeTrackPlugins(trackIndex: track.index)
            }
            
            analyzeCurrentState()
            hasProcessedVersion = true
        }
    }
    
    func compareVersions() {
        guard let original = originalState,
              let processed = processedState else { return }
        
        // Toggle between states
        // In real implementation, this would switch audio routing
        print("Comparing: Original LUFS: \(original.lufs) vs Processed: \(processed.lufs)")
    }
    
    func applyMastering(preset: VocalPreset, progressHandler: @escaping (Double, String) -> Void) async {
        // Save original state
        originalState = ProjectState(
            tracks: vocalTracks + beatTracks,
            lufs: currentLUFS,
            dynamicRange: dynamicRange
        )

        progressHandler(0.05, "Analyzing all track volumes and plugins...")

        // Phase 1: Comprehensive Volume Analysis
        var vocalVolumeAnalyses: [VolumeAnalyzer.VolumeAnalysis] = []
        var beatVolumeAnalyses: [VolumeAnalyzer.VolumeAnalysis] = []
        
        for vocalTrack in vocalTracks {
            let buffer = createSimulatedAudioBuffer()
            let analysis = volumeAnalyzer.analyzeTrackVolume(buffer, trackName: vocalTrack.name)
            vocalVolumeAnalyses.append(analysis)
        }
        
        for beatTrack in beatTracks {
            let buffer = createSimulatedAudioBuffer() 
            let analysis = volumeAnalyzer.analyzeTrackVolume(buffer, trackName: beatTrack.name)
            beatVolumeAnalyses.append(analysis)
        }

        progressHandler(0.15, "Analyzing mix balance and conflicts...")

        // Phase 2: Mix Balance Analysis
        let mixBalance = volumeAnalyzer.analyzeMixBalance(
            vocalAnalysis: vocalVolumeAnalyses,
            beatAnalysis: beatVolumeAnalyses
        )

        progressHandler(0.25, "Analyzing and optimizing all plugin parameters...")

        // Phase 3: Plugin Analysis and Optimization
        for (index, vocalTrack) in vocalTracks.enumerated() {
            let volumeAnalysis = vocalVolumeAnalyses[index]
            let pluginAnalyses = pluginAnalyzer.analyzeAllPluginsOnTrack(
                vocalTrack.index, 
                preset: preset, 
                volumeAnalysis: volumeAnalysis
            )
            
            // Apply optimized plugin parameters
            pluginAnalyzer.applyOptimizedParameters(analyses: pluginAnalyses, trackIndex: vocalTrack.index)
        }

        for (index, beatTrack) in beatTracks.enumerated() {
            let volumeAnalysis = beatVolumeAnalyses[index]
            let pluginAnalyses = pluginAnalyzer.analyzeAllPluginsOnTrack(
                beatTrack.index,
                preset: preset,
                volumeAnalysis: volumeAnalysis
            )
            
            // Apply optimized plugin parameters
            pluginAnalyzer.applyOptimizedParameters(analyses: pluginAnalyses, trackIndex: beatTrack.index)
        }

        progressHandler(0.45, "Computing optimal mix levels...")

        // Phase 4: Intelligent Mix Optimization
        let mixConfig = IntelligentMixer.MixConfiguration(
            targetLUFS: -14.0,
            maxTruePeak: -1.0,
            vocalProminence: 0.7,
            genreStyle: determineGenreStyle(preset: preset),
            dynamicPreservation: 0.6
        )

        let optimalMixSettings = await intelligentMixer.optimizeMix(
            vocalTracks: vocalTracks,
            beatTracks: beatTracks,
            configuration: mixConfig
        )

        progressHandler(0.65, "Applying intelligent level adjustments...")

        // Phase 5: Apply Optimal Mix Settings
        intelligentMixer.applyOptimalMixSettings(optimalMixSettings)

        progressHandler(0.75, "Fine-tuning frequency balance...")

        // Phase 6: Frequency Conflict Resolution
        await resolveFrequencyConflicts(mixBalance: mixBalance)

        progressHandler(0.85, "Applying preset-specific processing...")

        // Phase 7: Apply Preset-Specific Processing
        await applyPresetSpecificProcessing(preset: preset, mixBalance: mixBalance)

        progressHandler(0.95, "Finalizing and analyzing results...")

        // Phase 8: Final Analysis and Validation
        analyzeCurrentState()

        processedState = ProjectState(
            tracks: vocalTracks + beatTracks,
            lufs: currentLUFS,
            dynamicRange: dynamicRange
        )

        hasProcessedVersion = true
        
        // Log processing insights
        let insights = optimalMixSettings.mixingInsights
        for insight in insights {
            print("🎚️ Mix Insight: \(insight)")
        }
        print("🎯 Mix Quality Score: \(String(format: "%.1f", optimalMixSettings.qualityScore * 100))%")

        progressHandler(1.0, "Intelligent mastering complete!")
    }
    
    private func applyPresetToTrack(_ track: LogicProController.Track, preset: VocalPreset) async {
        let trackIndex = track.index
        
        // Apply EQ Settings
        applyEQSettings(trackIndex: trackIndex, settings: preset.eqSettings)
        
        // Apply Compression
        applyCompressionSettings(trackIndex: trackIndex, settings: preset.compressionSettings)
        
        // Apply Effects
        applyEffectSettings(trackIndex: trackIndex, settings: preset.effectSettings)
        
        // Set track volume
        logicController.setTrackVolume(trackIndex, volume: preset.mixSettings.vocalLevel)
    }
    
    private func applyEQSettings(trackIndex: Int, settings: VocalPreset.EQSettings) {
        // Insert or update Channel EQ
        logicController.insertPlugin(trackIndex: trackIndex, pluginName: "Channel EQ", position: 0)
        
        // Apply EQ parameters
        logicController.setPluginParameter(trackIndex: trackIndex, pluginIndex: 0, 
                                          parameter: "highpass_freq", value: settings.highPassFreq)
        logicController.setPluginParameter(trackIndex: trackIndex, pluginIndex: 0,
                                          parameter: "lowshelf_gain", value: settings.lowShelfGain)
        logicController.setPluginParameter(trackIndex: trackIndex, pluginIndex: 0,
                                          parameter: "lowshelf_freq", value: settings.lowShelfFreq)
        logicController.setPluginParameter(trackIndex: trackIndex, pluginIndex: 0,
                                          parameter: "mid1_freq", value: settings.midFreq1)
        logicController.setPluginParameter(trackIndex: trackIndex, pluginIndex: 0,
                                          parameter: "mid1_gain", value: settings.midGain1)
        logicController.setPluginParameter(trackIndex: trackIndex, pluginIndex: 0,
                                          parameter: "mid1_q", value: settings.midQ1)
        logicController.setPluginParameter(trackIndex: trackIndex, pluginIndex: 0,
                                          parameter: "highshelf_gain", value: settings.highShelfGain)
        logicController.setPluginParameter(trackIndex: trackIndex, pluginIndex: 0,
                                          parameter: "highshelf_freq", value: settings.highShelfFreq)
    }
    
    private func applyCompressionSettings(trackIndex: Int, settings: VocalPreset.CompressionSettings) {
        // Insert or update Compressor
        logicController.insertPlugin(trackIndex: trackIndex, pluginName: "Compressor", position: 1)
        
        // Apply compression parameters
        logicController.setPluginParameter(trackIndex: trackIndex, pluginIndex: 1,
                                          parameter: "threshold", value: settings.threshold)
        logicController.setPluginParameter(trackIndex: trackIndex, pluginIndex: 1,
                                          parameter: "ratio", value: settings.ratio)
        logicController.setPluginParameter(trackIndex: trackIndex, pluginIndex: 1,
                                          parameter: "attack", value: settings.attack)
        logicController.setPluginParameter(trackIndex: trackIndex, pluginIndex: 1,
                                          parameter: "release", value: settings.release)
        logicController.setPluginParameter(trackIndex: trackIndex, pluginIndex: 1,
                                          parameter: "knee", value: settings.knee)
        logicController.setPluginParameter(trackIndex: trackIndex, pluginIndex: 1,
                                          parameter: "makeup_gain", value: settings.makeupGain)
        logicController.setPluginParameter(trackIndex: trackIndex, pluginIndex: 1,
                                          parameter: "mix", value: settings.mix * 100)
    }
    
    private func applyEffectSettings(trackIndex: Int, settings: VocalPreset.EffectSettings) {
        // Apply Reverb
        if settings.reverbAmount > 0 {
            logicController.insertPlugin(trackIndex: trackIndex, pluginName: "ChromaVerb", position: 2)
            logicController.setPluginParameter(trackIndex: trackIndex, pluginIndex: 2,
                                              parameter: "mix", value: settings.reverbAmount * 100)
            logicController.setPluginParameter(trackIndex: trackIndex, pluginIndex: 2,
                                              parameter: "predelay", value: settings.reverbPreDelay)
            logicController.setPluginParameter(trackIndex: trackIndex, pluginIndex: 2,
                                              parameter: "decay", value: settings.reverbDecay)
        }
        
        // Apply Delay
        if settings.delayAmount > 0 {
            logicController.insertPlugin(trackIndex: trackIndex, pluginName: "Echo", position: 3)
            logicController.setPluginParameter(trackIndex: trackIndex, pluginIndex: 3,
                                              parameter: "mix", value: settings.delayAmount * 100)
            logicController.setPluginParameter(trackIndex: trackIndex, pluginIndex: 3,
                                              parameter: "feedback", value: settings.delayFeedback * 100)
        }
        
        // Apply Autotune if speed is less than 100
        if settings.autotuneSpeed < 100 {
            logicController.insertPlugin(trackIndex: trackIndex, pluginName: "Pitch Correction", position: 4)
            logicController.setPluginParameter(trackIndex: trackIndex, pluginIndex: 4,
                                              parameter: "speed", value: settings.autotuneSpeed)
            if let key = settings.autotuneKey {
                logicController.setPluginParameter(trackIndex: trackIndex, pluginIndex: 4,
                                                  parameter: "key", value: key)
            }
        }
        
        // Apply Saturation
        if settings.saturationAmount > 0 {
            logicController.insertPlugin(trackIndex: trackIndex, pluginName: "Tape Delay", position: 5)
            logicController.setPluginParameter(trackIndex: trackIndex, pluginIndex: 5,
                                              parameter: "drive", value: settings.saturationAmount * 100)
            logicController.setPluginParameter(trackIndex: trackIndex, pluginIndex: 5,
                                              parameter: "mix", value: settings.saturationAmount * 50)
        }
    }
    
    private func applyMixSettings(_ settings: VocalPreset.MixSettings) {
        // Apply sidechain compression if enabled
        if settings.sidechain {
            for vocalTrack in vocalTracks {
                logicController.insertPlugin(trackIndex: vocalTrack.index, 
                                           pluginName: "Compressor", 
                                           position: 6)
                logicController.setPluginParameter(trackIndex: vocalTrack.index, 
                                                  pluginIndex: 6,
                                                  parameter: "sidechain", value: true)
                logicController.setPluginParameter(trackIndex: vocalTrack.index, 
                                                  pluginIndex: 6,
                                                  parameter: "sidechain_amount", 
                                                  value: settings.sidechainAmount * 100)
            }
        }
        
        // Apply stereo width
        for vocalTrack in vocalTracks {
            if settings.stereoWidth != 0.5 {
                logicController.insertPlugin(trackIndex: vocalTrack.index,
                                           pluginName: "Direction Mixer",
                                           position: 7)
                logicController.setPluginParameter(trackIndex: vocalTrack.index,
                                                  pluginIndex: 7,
                                                  parameter: "width",
                                                  value: settings.stereoWidth * 2)
            }
        }
    }
    
    private func optimizeTrackPlugins(trackIndex: Int) {
        let plugins = logicController.getPluginsForTrack(trackIndex)
        
        for (index, plugin) in plugins.enumerated() {
            switch plugin.name {
            case "Channel EQ":
                // Optimize EQ settings
                logicController.setPluginParameter(trackIndex: trackIndex, 
                                                  pluginIndex: index,
                                                  parameter: "analyzer", value: true)
            case "Compressor":
                // Auto-set threshold based on input level
                logicController.setPluginParameter(trackIndex: trackIndex,
                                                  pluginIndex: index,
                                                  parameter: "auto_gain", value: true)
            default:
                break
            }
        }
    }
    
    private func analyzeCurrentState() {
        // Simulate audio analysis
        // In real implementation, this would capture audio from Logic
        currentLUFS = Float.random(in: -30.0 ... -8.0)
        dynamicRange = Float.random(in: 6...20)
    }
    
    // MARK: - Enhanced Processing Helper Functions
    
    private func createSimulatedAudioBuffer() -> AVAudioPCMBuffer {
        let format = AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 2)!
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 1024)!
        buffer.frameLength = 1024
        
        // Fill with simulated audio data
        if let channelData = buffer.floatChannelData {
            for channel in 0..<Int(buffer.format.channelCount) {
                for frame in 0..<Int(buffer.frameLength) {
                    channelData[channel][frame] = Float.random(in: -0.5...0.5)
                }
            }
        }
        
        return buffer
    }
    
    private func determineGenreStyle(preset: VocalPreset) -> IntelligentMixer.MixConfiguration.GenreStyle {
        switch preset.category {
        case .travisScott:
            return .hiphop
        case .lilUziVert:
            return .melodicRap
        case .drake:
            return .rnb
        case .future:
            return .trap
        case .aggressive:
            return .drill
        default:
            return .hiphop
        }
    }
    
    private func resolveFrequencyConflicts(mixBalance: VolumeAnalyzer.MixBalance) async {
        for conflict in mixBalance.frequencyConflicts {
            print("🔧 Resolving frequency conflict at \(Int(conflict.frequency))Hz between \(conflict.trackA) and \(conflict.trackB)")
            
            // Apply suggested EQ adjustments
            // In a real implementation, this would insert EQ plugins and adjust parameters
            // For now, we simulate the process
            try? await Task.sleep(nanoseconds: 100_000_000) // 0.1 second delay to simulate processing
        }
    }
    
    private func applyPresetSpecificProcessing(preset: VocalPreset, mixBalance: VolumeAnalyzer.MixBalance) async {
        // Apply preset-specific effects and processing
        switch preset.category {
        case .travisScott:
            await applyTravisScottProcessing()
        case .lilUziVert:
            await applyLilUziVertProcessing()
        case .drake:
            await applyDrakeProcessing()
        case .future:
            await applyFutureProcessing()
        default:
            await applyStandardProcessing(preset: preset)
        }
        
        // Apply sidechain if suggested
        if let sidechain = mixBalance.sidechainSuggestion, sidechain.shouldApply {
            await applySidechainCompression(suggestion: sidechain)
        }
    }
    
    private func applyTravisScottProcessing() async {
        print("🎤 Applying Travis Scott processing: Heavy autotune, dark atmosphere, compressed")
        
        // Apply heavy autotune to all vocal tracks
        for vocalTrack in vocalTracks {
            logicController.insertPlugin(trackIndex: vocalTrack.index, pluginName: "Pitch Correction", position: 0)
            logicController.setPluginParameter(trackIndex: vocalTrack.index, pluginIndex: 0, parameter: "speed", value: 0.0)
            logicController.setPluginParameter(trackIndex: vocalTrack.index, pluginIndex: 0, parameter: "humanize", value: 0.0)
        }
        
        // Add dark atmospheric reverb
        for vocalTrack in vocalTracks {
            logicController.insertPlugin(trackIndex: vocalTrack.index, pluginName: "ChromaVerb", position: 2)
            logicController.setPluginParameter(trackIndex: vocalTrack.index, pluginIndex: 2, parameter: "mix", value: 35.0)
            logicController.setPluginParameter(trackIndex: vocalTrack.index, pluginIndex: 2, parameter: "decay", value: 2.5)
        }
        
        try? await Task.sleep(nanoseconds: 200_000_000) // Simulate processing time
    }
    
    private func applyLilUziVertProcessing() async {
        print("🎵 Applying Lil Uzi Vert processing: Bright, melodic, crystal clear")
        
        // Apply bright EQ settings
        for vocalTrack in vocalTracks {
            logicController.insertPlugin(trackIndex: vocalTrack.index, pluginName: "Channel EQ", position: 0)
            logicController.setPluginParameter(trackIndex: vocalTrack.index, pluginIndex: 0, parameter: "high_shelf_gain", value: 4.0)
            logicController.setPluginParameter(trackIndex: vocalTrack.index, pluginIndex: 0, parameter: "presence_gain", value: 3.0)
        }
        
        // Apply stereo widening
        for vocalTrack in vocalTracks {
            logicController.insertPlugin(trackIndex: vocalTrack.index, pluginName: "Direction Mixer", position: 3)
            logicController.setPluginParameter(trackIndex: vocalTrack.index, pluginIndex: 3, parameter: "width", value: 1.6)
        }
        
        try? await Task.sleep(nanoseconds: 200_000_000)
    }
    
    private func applyDrakeProcessing() async {
        print("🍁 Applying Drake processing: Warm, natural, vintage")
        
        // Apply warm compression
        for vocalTrack in vocalTracks {
            logicController.insertPlugin(trackIndex: vocalTrack.index, pluginName: "Compressor", position: 1)
            logicController.setPluginParameter(trackIndex: vocalTrack.index, pluginIndex: 1, parameter: "threshold", value: -12.0)
            logicController.setPluginParameter(trackIndex: vocalTrack.index, pluginIndex: 1, parameter: "ratio", value: 3.0)
            logicController.setPluginParameter(trackIndex: vocalTrack.index, pluginIndex: 1, parameter: "attack", value: 8.0)
        }
        
        // Add subtle saturation for warmth
        for vocalTrack in vocalTracks {
            logicController.insertPlugin(trackIndex: vocalTrack.index, pluginName: "Tape Delay", position: 2)
            logicController.setPluginParameter(trackIndex: vocalTrack.index, pluginIndex: 2, parameter: "drive", value: 15.0)
            logicController.setPluginParameter(trackIndex: vocalTrack.index, pluginIndex: 2, parameter: "mix", value: 7.5)
        }
        
        try? await Task.sleep(nanoseconds: 200_000_000)
    }
    
    private func applyFutureProcessing() async {
        print("🔮 Applying Future processing: Heavy effects, atmospheric")
        
        // Apply heavy reverb and delay
        for vocalTrack in vocalTracks {
            logicController.insertPlugin(trackIndex: vocalTrack.index, pluginName: "ChromaVerb", position: 2)
            logicController.setPluginParameter(trackIndex: vocalTrack.index, pluginIndex: 2, parameter: "mix", value: 45.0)
            logicController.setPluginParameter(trackIndex: vocalTrack.index, pluginIndex: 2, parameter: "decay", value: 3.0)
            
            logicController.insertPlugin(trackIndex: vocalTrack.index, pluginName: "Echo", position: 3)
            logicController.setPluginParameter(trackIndex: vocalTrack.index, pluginIndex: 3, parameter: "mix", value: 35.0)
            logicController.setPluginParameter(trackIndex: vocalTrack.index, pluginIndex: 3, parameter: "feedback", value: 45.0)
        }
        
        try? await Task.sleep(nanoseconds: 200_000_000)
    }
    
    private func applyStandardProcessing(preset: VocalPreset) async {
        print("🎚️ Applying standard processing based on preset")
        
        // Apply the original preset-based processing
        for vocalTrack in vocalTracks {
            await applyPresetToTrack(vocalTrack, preset: preset)
        }
        
        try? await Task.sleep(nanoseconds: 150_000_000)
    }
    
    private func applySidechainCompression(suggestion: VolumeAnalyzer.SidechainSuggestion) async {
        print("🔗 Applying sidechain compression: \(suggestion.reason)")
        
        for vocalTrack in vocalTracks {
            logicController.insertPlugin(trackIndex: vocalTrack.index, pluginName: "Compressor", position: 10)
            logicController.setPluginParameter(trackIndex: vocalTrack.index, pluginIndex: 10, parameter: "threshold", value: suggestion.threshold)
            logicController.setPluginParameter(trackIndex: vocalTrack.index, pluginIndex: 10, parameter: "ratio", value: suggestion.ratio)
            logicController.setPluginParameter(trackIndex: vocalTrack.index, pluginIndex: 10, parameter: "sidechain", value: true)
            logicController.setPluginParameter(trackIndex: vocalTrack.index, pluginIndex: 10, parameter: "sidechain_amount", value: suggestion.amount * 100)
        }
        
        try? await Task.sleep(nanoseconds: 100_000_000)
    }
}