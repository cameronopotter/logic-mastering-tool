import Foundation
import AVFoundation

public class MasteringSession {
    
    public struct SessionConfiguration {
        let projectName: String
        let sampleRate: Int
        let bitDepth: Int
        let tempo: Double
        let key: String?
        let targetLUFS: Float
        let maxTruePeak: Float
        
        public init(projectName: String = "Untitled",
                   sampleRate: Int = 44100,
                   bitDepth: Int = 24,
                   tempo: Double = 120.0,
                   key: String? = nil,
                   targetLUFS: Float = -14.0,
                   maxTruePeak: Float = -1.0) {
            self.projectName = projectName
            self.sampleRate = sampleRate
            self.bitDepth = bitDepth
            self.tempo = tempo
            self.key = key
            self.targetLUFS = targetLUFS
            self.maxTruePeak = maxTruePeak
        }
    }
    
    public struct ProcessingReport {
        let originalLUFS: Float
        let processedLUFS: Float
        let originalDynamicRange: Float
        let processedDynamicRange: Float
        let processingChain: [ProcessingStep]
        let warnings: [String]
        let recommendations: [String]
        let processingTime: TimeInterval
        
        public struct ProcessingStep {
            let name: String
            let type: ProcessingType
            let parameters: [String: String]
            let gainReduction: Float?
            
            public enum ProcessingType {
                case eq
                case compression
                case limiting
                case reverb
                case delay
                case saturation
                case deessing
                case gating
            }
        }
    }
    
    private let configuration: SessionConfiguration
    private let logicController: LogicProController
    private let pluginController: PluginController
    private let audioAnalyzer: AudioAnalyzer
    private let masteringEngine: MasteringEngine
    
    private var sessionHistory: [ProcessingReport] = []
    private var currentPreset: VocalPreset?
    
    public init(configuration: SessionConfiguration) {
        self.configuration = configuration
        self.logicController = LogicProController()
        self.pluginController = PluginController()
        self.audioAnalyzer = AudioAnalyzer()
        self.masteringEngine = MasteringEngine()
        
        configureMasteringEngine()
    }
    
    private func configureMasteringEngine() {
        let parameters = MasteringEngine.ProcessingParameters(
            sampleRate: Float(configuration.sampleRate),
            blockSize: 512,
            channels: 2
        )
        masteringEngine.configure(parameters: parameters)
    }
    
    // MARK: - Main Processing Functions
    
    public func performIntelligentMastering(preset: VocalPreset, 
                                          progressCallback: @escaping (Double, String) -> Void) async -> ProcessingReport {
        let startTime = Date()
        progressCallback(0.0, "Initializing mastering session...")
        
        // Phase 1: Analysis
        progressCallback(0.1, "Analyzing project structure...")
        guard let project = logicController.getCurrentProject() else {
            return createErrorReport(message: "Unable to connect to Logic Pro X")
        }
        
        let vocalTracks = project.tracks.filter { $0.type == .vocal }
        let beatTracks = project.tracks.filter { $0.type == .beat || $0.type == .instrument }
        
        progressCallback(0.2, "Analyzing audio content...")
        let analysisResults = await analyzeProjectAudio(tracks: project.tracks)
        
        // Phase 2: Intelligent Processing
        progressCallback(0.3, "Applying intelligent vocal processing...")
        var processingSteps: [ProcessingReport.ProcessingStep] = []
        
        for (index, track) in vocalTracks.enumerated() {
            let trackProgress = 0.3 + (Double(index) / Double(vocalTracks.count)) * 0.4
            progressCallback(trackProgress, "Processing vocal track: \(track.name)")
            
            let trackSteps = await processVocalTrack(track, 
                                                   preset: preset, 
                                                   analysisResult: analysisResults.first)
            processingSteps.append(contentsOf: trackSteps)
        }
        
        // Phase 3: Mix Balance
        progressCallback(0.7, "Balancing mix levels...")
        let mixSteps = await balanceMixLevels(vocalTracks: vocalTracks, 
                                           beatTracks: beatTracks, 
                                           preset: preset)
        processingSteps.append(contentsOf: mixSteps)
        
        // Phase 4: Master Bus Processing
        progressCallback(0.85, "Applying master bus processing...")
        let masterSteps = await applyMasterBusProcessing(preset: preset)
        processingSteps.append(contentsOf: masterSteps)
        
        // Phase 5: Final Analysis
        progressCallback(0.95, "Performing final analysis...")
        let finalAnalysis = await analyzeProjectAudio(tracks: project.tracks)
        
        let processingTime = Date().timeIntervalSince(startTime)
        progressCallback(1.0, "Mastering complete!")
        
        let report = ProcessingReport(
            originalLUFS: analysisResults.first?.lufs ?? -23.0,
            processedLUFS: finalAnalysis.first?.lufs ?? -14.0,
            originalDynamicRange: analysisResults.first?.dynamicRange ?? 12.0,
            processedDynamicRange: finalAnalysis.first?.dynamicRange ?? 8.0,
            processingChain: processingSteps,
            warnings: generateWarnings(finalAnalysis),
            recommendations: generateRecommendations(finalAnalysis, preset: preset),
            processingTime: processingTime
        )
        
        sessionHistory.append(report)
        return report
    }
    
    // MARK: - Track Processing
    
    private func processVocalTrack(_ track: LogicProController.Track,
                                  preset: VocalPreset,
                                  analysisResult: AudioAnalyzer.AnalysisResult?) async -> [ProcessingReport.ProcessingStep] {
        var steps: [ProcessingReport.ProcessingStep] = []
        
        // Step 1: Surgical EQ (problem frequency removal)
        if let analysis = analysisResult {
            let surgicalSteps = applySurgicalEQ(track: track, analysis: analysis)
            steps.append(contentsOf: surgicalSteps)
        }
        
        // Step 2: Tonal EQ (preset-based shaping)
        pluginController.applyChannelEQSettings(track.index, settings: preset.eqSettings)
        steps.append(ProcessingReport.ProcessingStep(
            name: "Tonal EQ",
            type: .eq,
            parameters: [
                "highpass": "\(preset.eqSettings.highPassFreq)",
                "low_shelf": "\(preset.eqSettings.lowShelfGain)",
                "presence": "\(preset.eqSettings.midGain2)",
                "air": "\(preset.eqSettings.airBoostGain)"
            ],
            gainReduction: nil
        ))
        
        // Step 3: Compression
        pluginController.applyCompressorSettings(track.index, settings: preset.compressionSettings)
        let gainReduction = calculateExpectedGainReduction(preset.compressionSettings)
        steps.append(ProcessingReport.ProcessingStep(
            name: "Vocal Compression",
            type: .compression,
            parameters: [
                "threshold": "\(preset.compressionSettings.threshold)",
                "ratio": "\(preset.compressionSettings.ratio)",
                "attack": "\(preset.compressionSettings.attack)",
                "release": "\(preset.compressionSettings.release)"
            ],
            gainReduction: gainReduction
        ))
        
        // Step 4: De-essing (if needed)
        if needsDeessing(analysisResult) {
            logicController.insertPlugin(trackIndex: track.index, pluginName: "DeEsser", position: 2)
            logicController.setPluginParameter(trackIndex: track.index, pluginIndex: 2, 
                                             parameter: "frequency", value: 6500.0)
            logicController.setPluginParameter(trackIndex: track.index, pluginIndex: 2, 
                                             parameter: "strength", value: 3.0)
            
            steps.append(ProcessingReport.ProcessingStep(
                name: "De-essing",
                type: .deessing,
                parameters: ["frequency": "6500.0", "strength": "3.0"],
                gainReduction: -2.0
            ))
        }
        
        // Step 5: Effects (Reverb, Delay)
        pluginController.applyReverbSettings(track.index, settings: preset.effectSettings)
        pluginController.applyDelaySettings(track.index, settings: preset.effectSettings)
        
        if preset.effectSettings.reverbAmount > 0 {
            steps.append(ProcessingReport.ProcessingStep(
                name: "Reverb",
                type: .reverb,
                parameters: [
                    "type": preset.effectSettings.reverbType,
                    "amount": "\(preset.effectSettings.reverbAmount)",
                    "decay": "\(preset.effectSettings.reverbDecay)"
                ],
                gainReduction: nil
            ))
        }
        
        // Step 6: Saturation (if preset requires)
        if preset.effectSettings.saturationAmount > 0 {
            logicController.insertPlugin(trackIndex: track.index, pluginName: "Tape Delay", position: 5)
            logicController.setPluginParameter(trackIndex: track.index, pluginIndex: 5, 
                                             parameter: "drive", value: preset.effectSettings.saturationAmount * 100)
            
            steps.append(ProcessingReport.ProcessingStep(
                name: "Harmonic Saturation",
                type: .saturation,
                parameters: ["drive": "\(preset.effectSettings.saturationAmount)"],
                gainReduction: nil
            ))
        }
        
        return steps
    }
    
    private func applySurgicalEQ(track: LogicProController.Track, 
                                analysis: AudioAnalyzer.AnalysisResult) -> [ProcessingReport.ProcessingStep] {
        var steps: [ProcessingReport.ProcessingStep] = []
        
        // Identify problem frequencies based on spectral analysis
        let problemFrequencies = identifyProblemFrequencies(analysis)
        
        if !problemFrequencies.isEmpty {
            // Insert a second EQ for surgical cuts
            logicController.insertPlugin(trackIndex: track.index, pluginName: "Channel EQ", position: 0)
            
            for (frequency, severity) in problemFrequencies {
                let gain = -severity * 3.0 // Convert severity to dB cut
                let q = 4.0 // Narrow Q for surgical cuts
                
                // Apply cut (simplified - would use multiple bands in real implementation)
                logicController.setPluginParameter(trackIndex: track.index, pluginIndex: 0, 
                                                 parameter: "mid1_freq", value: frequency)
                logicController.setPluginParameter(trackIndex: track.index, pluginIndex: 0, 
                                                 parameter: "mid1_gain", value: gain)
                logicController.setPluginParameter(trackIndex: track.index, pluginIndex: 0, 
                                                 parameter: "mid1_q", value: Float(q))
            }
            
            steps.append(ProcessingReport.ProcessingStep(
                name: "Surgical EQ",
                type: .eq,
                parameters: ["cuts": "\(problemFrequencies.count)"],
                gainReduction: nil
            ))
        }
        
        return steps
    }
    
    private func identifyProblemFrequencies(_ analysis: AudioAnalyzer.AnalysisResult) -> [(frequency: Float, severity: Float)] {
        var problems: [(frequency: Float, severity: Float)] = []
        
        // Analyze spectrum for resonances and harsh frequencies
        let spectrum = analysis.frequencySpectrum
        let sampleRate: Float = 44100.0
        
        for (index, magnitude) in spectrum.enumerated() {
            let frequency = Float(index) * sampleRate / Float(spectrum.count * 2)
            
            // Skip low frequencies
            guard frequency > 100 else { continue }
            
            // Look for peaks that are significantly above neighboring frequencies
            if index > 5 && index < spectrum.count - 5 {
                let neighborAverage = (spectrum[index-5...index-1].reduce(0, +) + 
                                     spectrum[index+1...index+5].reduce(0, +)) / 10.0
                
                if magnitude > neighborAverage * 2.0 {
                    let severity = min((magnitude - neighborAverage) / neighborAverage, 1.0)
                    
                    // Focus on problematic frequency ranges
                    if (200...600).contains(frequency) || // Muddy range
                       (800...1500).contains(frequency) || // Nasal range
                       (5000...8000).contains(frequency) { // Harsh sibilance
                        problems.append((frequency: frequency, severity: severity))
                    }
                }
            }
        }
        
        return problems.sorted { $0.severity > $1.severity }.prefix(3).map { $0 }
    }
    
    private func balanceMixLevels(vocalTracks: [LogicProController.Track],
                                 beatTracks: [LogicProController.Track],
                                 preset: VocalPreset) async -> [ProcessingReport.ProcessingStep] {
        var steps: [ProcessingReport.ProcessingStep] = []
        
        // Set vocal levels
        for track in vocalTracks {
            logicController.setTrackVolume(track.index, volume: preset.mixSettings.vocalLevel)
        }
        
        // Set beat levels
        for track in beatTracks {
            logicController.setTrackVolume(track.index, volume: preset.mixSettings.beatLevel)
        }
        
        // Apply sidechain compression if enabled
        if preset.mixSettings.sidechain {
            for track in vocalTracks {
                logicController.insertPlugin(trackIndex: track.index, pluginName: "Compressor", position: 10)
                logicController.setPluginParameter(trackIndex: track.index, pluginIndex: 10,
                                                 parameter: "sidechain", value: true)
                logicController.setPluginParameter(trackIndex: track.index, pluginIndex: 10,
                                                 parameter: "threshold", value: -20.0)
                logicController.setPluginParameter(trackIndex: track.index, pluginIndex: 10,
                                                 parameter: "ratio", value: 4.0)
            }
            
            steps.append(ProcessingReport.ProcessingStep(
                name: "Sidechain Compression",
                type: .compression,
                parameters: ["amount": "\(preset.mixSettings.sidechainAmount)"],
                gainReduction: -1.5
            ))
        }
        
        steps.append(ProcessingReport.ProcessingStep(
            name: "Mix Balance",
            type: .eq, // Categorizing as EQ since it's level adjustment
            parameters: [
                "vocal_level": "\(preset.mixSettings.vocalLevel)",
                "beat_level": "\(preset.mixSettings.beatLevel)"
            ],
            gainReduction: nil
        ))
        
        return steps
    }
    
    private func applyMasterBusProcessing(preset: VocalPreset) async -> [ProcessingReport.ProcessingStep] {
        var steps: [ProcessingReport.ProcessingStep] = []
        
        // Get master bus (usually last track or dedicated master track)
        let allTracks = logicController.getAllTracks()
        guard let masterTrack = allTracks.last else { return steps }
        
        // Apply gentle master bus compression for glue
        logicController.insertPlugin(trackIndex: masterTrack.index, pluginName: "Compressor", position: 0)
        logicController.setPluginParameter(trackIndex: masterTrack.index, pluginIndex: 0,
                                         parameter: "threshold", value: -6.0)
        logicController.setPluginParameter(trackIndex: masterTrack.index, pluginIndex: 0,
                                         parameter: "ratio", value: 2.0)
        logicController.setPluginParameter(trackIndex: masterTrack.index, pluginIndex: 0,
                                         parameter: "attack", value: 30.0)
        logicController.setPluginParameter(trackIndex: masterTrack.index, pluginIndex: 0,
                                         parameter: "release", value: 100.0)
        
        steps.append(ProcessingReport.ProcessingStep(
            name: "Master Bus Glue",
            type: .compression,
            parameters: ["threshold": "-6.0", "ratio": "2.0"],
            gainReduction: -1.0
        ))
        
        // Apply limiting to reach target LUFS
        logicController.insertPlugin(trackIndex: masterTrack.index, pluginName: "Adaptive Limiter", position: 1)
        logicController.setPluginParameter(trackIndex: masterTrack.index, pluginIndex: 1,
                                         parameter: "out_ceiling", value: configuration.maxTruePeak)
        logicController.setPluginParameter(trackIndex: masterTrack.index, pluginIndex: 1,
                                         parameter: "gain", value: calculateLimitingGain())
        
        steps.append(ProcessingReport.ProcessingStep(
            name: "Master Limiting",
            type: .limiting,
            parameters: ["ceiling": "\(configuration.maxTruePeak)", "target_lufs": "\(configuration.targetLUFS)"],
            gainReduction: -2.0
        ))
        
        return steps
    }
    
    // MARK: - Analysis Functions
    
    private func analyzeProjectAudio(tracks: [LogicProController.Track]) async -> [AudioAnalyzer.AnalysisResult] {
        var results: [AudioAnalyzer.AnalysisResult] = []
        
        // In a real implementation, this would capture audio from Logic Pro X
        // For now, we'll simulate analysis results
        for track in tracks {
            let simulatedResult = AudioAnalyzer.AnalysisResult(
                peakLevel: Float.random(in: 0.1...0.9),
                rmsLevel: Float.random(in: 0.05...0.3),
                lufs: Float.random(in: -30.0 ... -8.0),
                frequencySpectrum: generateSimulatedSpectrum(),
                dominantFrequencies: [440.0, 880.0, 1760.0],
                spectralCentroid: Float.random(in: 1000...3000),
                isVocal: track.type == .vocal,
                dynamicRange: Float.random(in: 6...20),
                stereoWidth: Float.random(in: 0.3...0.9)
            )
            results.append(simulatedResult)
        }
        
        return results
    }
    
    // MARK: - Helper Functions
    
    private func needsDeessing(_ analysis: AudioAnalyzer.AnalysisResult?) -> Bool {
        guard let analysis = analysis else { return false }
        return analysis.spectralCentroid > 5000 && analysis.isVocal
    }
    
    private func calculateExpectedGainReduction(_ settings: VocalPreset.CompressionSettings) -> Float {
        // Estimate gain reduction based on threshold and ratio
        let inputLevel: Float = -12.0 // Assumed average vocal level
        if inputLevel > settings.threshold {
            let overThreshold = inputLevel - settings.threshold
            let gainReduction = overThreshold * (1.0 - 1.0/settings.ratio)
            return -gainReduction
        }
        return 0.0
    }
    
    private func calculateLimitingGain() -> Float {
        // Calculate how much limiting gain is needed to reach target LUFS
        let currentLUFS: Float = -18.0 // Estimated current level
        return configuration.targetLUFS - currentLUFS
    }
    
    private func generateWarnings(_ analysisResults: [AudioAnalyzer.AnalysisResult]) -> [String] {
        var warnings: [String] = []
        
        for result in analysisResults {
            if result.lufs > -6.0 {
                warnings.append("Excessive limiting detected - may cause distortion")
            }
            if result.dynamicRange < 4.0 {
                warnings.append("Very low dynamic range - consider less compression")
            }
            if result.peakLevel > 0.95 {
                warnings.append("Clipping detected in audio signal")
            }
        }
        
        return warnings
    }
    
    private func generateRecommendations(_ analysisResults: [AudioAnalyzer.AnalysisResult], preset: VocalPreset) -> [String] {
        var recommendations: [String] = []
        
        for result in analysisResults {
            if result.lufs < -16.0 {
                recommendations.append("Consider increasing overall level for streaming platforms")
            }
            if result.stereoWidth < 0.2 && preset.category != .drake {
                recommendations.append("Vocals could benefit from wider stereo image")
            }
            if result.spectralCentroid < 1500 && result.isVocal {
                recommendations.append("Consider brightening vocals with high-frequency boost")
            }
        }
        
        return recommendations
    }
    
    private func generateSimulatedSpectrum() -> [Float] {
        return (0..<1024).map { _ in Float.random(in: 0...1) }
    }
    
    private func createErrorReport(message: String) -> ProcessingReport {
        return ProcessingReport(
            originalLUFS: -23.0,
            processedLUFS: -23.0,
            originalDynamicRange: 0.0,
            processedDynamicRange: 0.0,
            processingChain: [],
            warnings: [message],
            recommendations: ["Please ensure Logic Pro X is running with a project open"],
            processingTime: 0.0
        )
    }
    
    // MARK: - Session Management
    
    public func getSessionHistory() -> [ProcessingReport] {
        return sessionHistory
    }
    
    public func exportProcessingReport(_ report: ProcessingReport) -> URL? {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .prettyPrinted
        
        guard let data = try? encoder.encode(report) else { return nil }
        
        let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        let reportURL = documentsPath.appendingPathComponent("processing_report_\(Date().timeIntervalSince1970).json")
        
        try? data.write(to: reportURL)
        return reportURL
    }
}

// MARK: - ProcessingReport Codable
extension MasteringSession.ProcessingReport: Codable {}
extension MasteringSession.ProcessingReport.ProcessingStep: Codable {}
extension MasteringSession.ProcessingReport.ProcessingStep.ProcessingType: Codable {}