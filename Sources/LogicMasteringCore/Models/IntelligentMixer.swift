import Foundation
import AVFoundation

public class IntelligentMixer {
    
    public struct MixConfiguration {
        public let targetLUFS: Float
        public let maxTruePeak: Float
        public let vocalProminence: Float      // 0.0-1.0, how prominent vocals should be
        public let genreStyle: GenreStyle
        public let dynamicPreservation: Float  // 0.0-1.0, how much dynamics to preserve
        
        public init(targetLUFS: Float, maxTruePeak: Float, vocalProminence: Float, 
                   genreStyle: GenreStyle, dynamicPreservation: Float) {
            self.targetLUFS = targetLUFS
            self.maxTruePeak = maxTruePeak
            self.vocalProminence = vocalProminence
            self.genreStyle = genreStyle
            self.dynamicPreservation = dynamicPreservation
        }
        
        public enum GenreStyle {
            case hiphop
            case trap  
            case rnb
            case pop
            case drill
            case melodicRap
        }
    }
    
    public struct OptimalMixSettings {
        public let vocalLevels: [Int: Float]        // Track index -> dB adjustment
        public let beatLevels: [Int: Float]         // Track index -> dB adjustment  
        public let frequencyAdjustments: [FrequencyAdjustment]
        public let dynamicAdjustments: [DynamicAdjustment]
        public let spatialAdjustments: [SpatialAdjustment]
        public let mixingInsights: [String]
        public let qualityScore: Float              // 0.0-1.0
    }
    
    public struct FrequencyAdjustment {
        public let trackIndex: Int
        public let frequency: Float
        public let gain: Float
        public let q: Float
        public let reason: String
    }
    
    public struct DynamicAdjustment {
        public let trackIndex: Int
        public let type: DynamicType
        public let threshold: Float
        public let ratio: Float
        public let attack: Float
        public let release: Float
        public let reason: String
        
        public enum DynamicType {
            case compression
            case sidechain
            case gating
            case limiting
        }
    }
    
    public struct SpatialAdjustment {
        public let trackIndex: Int
        public let pan: Float           // -1.0 to 1.0
        public let width: Float         // 0.0 to 2.0
        public let depth: Float         // 0.0 to 1.0 (reverb amount)
        public let reason: String
    }
    
    private let volumeAnalyzer: VolumeAnalyzer
    private let pluginAnalyzer: PluginAnalyzer
    private let logicController: LogicProController
    
    public init() {
        self.volumeAnalyzer = VolumeAnalyzer()
        self.pluginAnalyzer = PluginAnalyzer()
        self.logicController = LogicProController()
    }
    
    // MARK: - Intelligent Mix Optimization
    
    public func optimizeMix(vocalTracks: [LogicProController.Track],
                          beatTracks: [LogicProController.Track], 
                          configuration: MixConfiguration) async -> OptimalMixSettings {
        
        // Phase 1: Comprehensive Analysis
        let vocalAnalyses = await analyzeVocalTracks(vocalTracks)
        let beatAnalyses = await analyzeBeatTracks(beatTracks)
        
        // Phase 2: Mix Balance Calculation  
        let mixBalance = volumeAnalyzer.analyzeMixBalance(
            vocalAnalysis: vocalAnalyses.map { $0.volumeAnalysis },
            beatAnalysis: beatAnalyses.map { $0.volumeAnalysis }
        )
        
        // Phase 3: Optimal Level Calculation
        let optimalLevels = calculateOptimalLevels(
            vocalAnalyses: vocalAnalyses,
            beatAnalyses: beatAnalyses,
            mixBalance: mixBalance,
            configuration: configuration
        )
        
        // Phase 4: Frequency Conflict Resolution
        let frequencyAdjustments = resolveFrequencyConflicts(
            vocalAnalyses: vocalAnalyses,
            beatAnalyses: beatAnalyses,
            configuration: configuration
        )
        
        // Phase 5: Dynamic Processing Optimization
        let dynamicAdjustments = optimizeDynamicProcessing(
            vocalAnalyses: vocalAnalyses,
            beatAnalyses: beatAnalyses,
            configuration: configuration
        )
        
        // Phase 6: Spatial Positioning
        let spatialAdjustments = optimizeSpatialPositioning(
            vocalTracks: vocalTracks,
            beatTracks: beatTracks,
            configuration: configuration
        )
        
        // Phase 7: Generate Insights and Quality Score
        let insights = generateMixingInsights(
            vocalAnalyses: vocalAnalyses,
            beatAnalyses: beatAnalyses,
            mixBalance: mixBalance
        )
        
        let qualityScore = calculateMixQualityScore(
            vocalAnalyses: vocalAnalyses,
            beatAnalyses: beatAnalyses,
            mixBalance: mixBalance
        )
        
        return OptimalMixSettings(
            vocalLevels: optimalLevels.vocalLevels,
            beatLevels: optimalLevels.beatLevels,
            frequencyAdjustments: frequencyAdjustments,
            dynamicAdjustments: dynamicAdjustments,
            spatialAdjustments: spatialAdjustments,
            mixingInsights: insights,
            qualityScore: qualityScore
        )
    }
    
    // MARK: - Track Analysis
    
    private struct TrackAnalysis {
        let track: LogicProController.Track
        let volumeAnalysis: VolumeAnalyzer.VolumeAnalysis
        let pluginAnalyses: [PluginAnalyzer.PluginAnalysis]
        let role: TrackRole
        let importance: Float
    }
    
    private enum TrackRole {
        case leadVocal
        case harmonyVocal
        case adLib
        case kick
        case snare
        case hiHats
        case bass
        case melody
        case pad
        case fx
    }
    
    private func analyzeVocalTracks(_ tracks: [LogicProController.Track]) async -> [TrackAnalysis] {
        var analyses: [TrackAnalysis] = []
        
        for track in tracks {
            // Simulate audio buffer analysis - in real implementation would capture from Logic
            let buffer = createSimulatedBuffer()
            let volumeAnalysis = volumeAnalyzer.analyzeTrackVolume(buffer, trackName: track.name)
            let pluginAnalyses = pluginAnalyzer.analyzeAllPluginsOnTrack(
                track.index, 
                preset: getDefaultPreset(), 
                volumeAnalysis: volumeAnalysis
            )
            
            let role = determineVocalRole(track: track, volumeAnalysis: volumeAnalysis)
            let importance = calculateTrackImportance(role: role, volumeAnalysis: volumeAnalysis)
            
            analyses.append(TrackAnalysis(
                track: track,
                volumeAnalysis: volumeAnalysis,
                pluginAnalyses: pluginAnalyses,
                role: role,
                importance: importance
            ))
        }
        
        return analyses
    }
    
    private func analyzeBeatTracks(_ tracks: [LogicProController.Track]) async -> [TrackAnalysis] {
        var analyses: [TrackAnalysis] = []
        
        for track in tracks {
            let buffer = createSimulatedBuffer()
            let volumeAnalysis = volumeAnalyzer.analyzeTrackVolume(buffer, trackName: track.name)
            let pluginAnalyses = pluginAnalyzer.analyzeAllPluginsOnTrack(
                track.index,
                preset: getDefaultPreset(),
                volumeAnalysis: volumeAnalysis
            )
            
            let role = determineBeatRole(track: track, volumeAnalysis: volumeAnalysis)
            let importance = calculateTrackImportance(role: role, volumeAnalysis: volumeAnalysis)
            
            analyses.append(TrackAnalysis(
                track: track,
                volumeAnalysis: volumeAnalysis,
                pluginAnalyses: pluginAnalyses,
                role: role,
                importance: importance
            ))
        }
        
        return analyses
    }
    
    // MARK: - Optimal Level Calculation
    
    private func calculateOptimalLevels(vocalAnalyses: [TrackAnalysis],
                                       beatAnalyses: [TrackAnalysis],
                                       mixBalance: VolumeAnalyzer.MixBalance,
                                       configuration: MixConfiguration) -> (vocalLevels: [Int: Float], beatLevels: [Int: Float]) {
        
        var vocalLevels: [Int: Float] = [:]
        var beatLevels: [Int: Float] = [:]
        
        // Calculate total vocal and beat loudness
        let totalVocalLUFS = calculateCombinedLUFS(vocalAnalyses.map { $0.volumeAnalysis })
        let totalBeatLUFS = calculateCombinedLUFS(beatAnalyses.map { $0.volumeAnalysis })
        
        // Determine target balance based on genre and vocal prominence
        let targetVocalToBeatRatio = calculateTargetRatio(
            genreStyle: configuration.genreStyle,
            vocalProminence: configuration.vocalProminence
        )
        
        // Calculate overall gain needed to reach target LUFS
        let combinedCurrent = 10 * log10(
            pow(10, totalVocalLUFS / 10) + pow(10, totalBeatLUFS / 10)
        )
        let overallGain = configuration.targetLUFS - combinedCurrent
        
        // Distribute gains to achieve target ratio
        for vocalAnalysis in vocalAnalyses {
            let trackGain = calculateVocalTrackGain(
                analysis: vocalAnalysis,
                targetRatio: targetVocalToBeatRatio,
                overallGain: overallGain,
                configuration: configuration
            )
            vocalLevels[vocalAnalysis.track.index] = trackGain
        }
        
        for beatAnalysis in beatAnalyses {
            let trackGain = calculateBeatTrackGain(
                analysis: beatAnalysis,
                targetRatio: targetVocalToBeatRatio,
                overallGain: overallGain,
                configuration: configuration
            )
            beatLevels[beatAnalysis.track.index] = trackGain
        }
        
        return (vocalLevels: vocalLevels, beatLevels: beatLevels)
    }
    
    private func calculateVocalTrackGain(analysis: TrackAnalysis,
                                        targetRatio: Float,
                                        overallGain: Float,
                                        configuration: MixConfiguration) -> Float {
        
        var baseGain = overallGain + (targetRatio / 2)
        
        // Adjust based on track importance
        baseGain += (analysis.importance - 0.5) * 6.0 // ±3dB for importance
        
        // Adjust based on track role
        switch analysis.role {
        case .leadVocal:
            baseGain += 2.0 // Lead vocal boost
        case .harmonyVocal:
            baseGain -= 4.0 // Harmony reduction
        case .adLib:
            baseGain -= 6.0 // Ad-lib reduction
        default:
            break
        }
        
        // Adjust based on current loudness
        let currentLUFS = analysis.volumeAnalysis.lufs
        if currentLUFS > -6.0 {
            baseGain -= 3.0 // Reduce overly loud tracks
        } else if currentLUFS < -24.0 {
            baseGain += 3.0 // Boost quiet tracks
        }
        
        // Clamp to reasonable range
        return max(-12.0, min(12.0, baseGain))
    }
    
    private func calculateBeatTrackGain(analysis: TrackAnalysis,
                                       targetRatio: Float,
                                       overallGain: Float,
                                       configuration: MixConfiguration) -> Float {
        
        var baseGain = overallGain - (targetRatio / 2)
        
        // Adjust based on track role
        switch analysis.role {
        case .kick:
            baseGain += 1.0 // Kick prominence
        case .snare:
            baseGain += 0.5 // Snare presence
        case .bass:
            baseGain += 1.5 // Bass foundation
        case .hiHats:
            baseGain -= 2.0 // Hi-hats sit back
        case .pad:
            baseGain -= 4.0 // Pads in background
        default:
            break
        }
        
        // Genre-specific adjustments
        switch configuration.genreStyle {
        case .trap:
            if analysis.role == .hiHats {
                baseGain += 2.0 // Trap hi-hats are prominent
            }
        case .drill:
            if analysis.role == .kick {
                baseGain += 2.0 // Heavy kick in drill
            }
        default:
            break
        }
        
        return max(-12.0, min(12.0, baseGain))
    }
    
    // MARK: - Frequency Conflict Resolution
    
    private func resolveFrequencyConflicts(vocalAnalyses: [TrackAnalysis],
                                          beatAnalyses: [TrackAnalysis],
                                          configuration: MixConfiguration) -> [FrequencyAdjustment] {
        
        var adjustments: [FrequencyAdjustment] = []
        
        // Identify and resolve common frequency conflicts
        let conflicts = identifyFrequencyConflicts(vocalAnalyses: vocalAnalyses, beatAnalyses: beatAnalyses)
        
        for conflict in conflicts {
            // Resolve conflict by cutting competing frequency on less important track
            let vocalImportance = vocalAnalyses.first { $0.track.name == conflict.trackA }?.importance ?? 0.5
            let beatImportance = beatAnalyses.first { $0.track.name == conflict.trackB }?.importance ?? 0.5
            
            if vocalImportance > beatImportance {
                // Cut frequency on beat track
                if let beatTrack = beatAnalyses.first(where: { $0.track.name == conflict.trackB }) {
                    adjustments.append(FrequencyAdjustment(
                        trackIndex: beatTrack.track.index,
                        frequency: conflict.frequency,
                        gain: -(conflict.severity * 4), // Up to -4dB cut
                        q: 2.0,
                        reason: "Resolve vocal conflict at \(Int(conflict.frequency))Hz"
                    ))
                }
            } else {
                // Cut frequency on vocal track (less common)
                if let vocalTrack = vocalAnalyses.first(where: { $0.track.name == conflict.trackA }) {
                    adjustments.append(FrequencyAdjustment(
                        trackIndex: vocalTrack.track.index,
                        frequency: conflict.frequency,
                        gain: -(conflict.severity * 2), // Gentler cut on vocals
                        q: 1.5,
                        reason: "Resolve instrumental conflict at \(Int(conflict.frequency))Hz"
                    ))
                }
            }
        }
        
        // Add complementary EQ moves
        adjustments += createComplementaryEQ(vocalAnalyses: vocalAnalyses, 
                                           beatAnalyses: beatAnalyses,
                                           configuration: configuration)
        
        return adjustments
    }
    
    private func createComplementaryEQ(vocalAnalyses: [TrackAnalysis],
                                      beatAnalyses: [TrackAnalysis],
                                      configuration: MixConfiguration) -> [FrequencyAdjustment] {
        
        var adjustments: [FrequencyAdjustment] = []
        
        // Vocal clarity enhancements
        for vocalAnalysis in vocalAnalyses {
            if vocalAnalysis.role == .leadVocal {
                let spectralBalance = vocalAnalysis.volumeAnalysis.spectralBalance
                
                // Boost vocal presence if lacking
                if spectralBalance.presenceRatio < 0.25 {
                    adjustments.append(FrequencyAdjustment(
                        trackIndex: vocalAnalysis.track.index,
                        frequency: 3000.0,
                        gain: 2.0,
                        q: 0.8,
                        reason: "Enhance vocal presence and clarity"
                    ))
                }
                
                // Cut muddiness
                if spectralBalance.lowMidRatio > 0.3 {
                    adjustments.append(FrequencyAdjustment(
                        trackIndex: vocalAnalysis.track.index,
                        frequency: 350.0,
                        gain: -2.5,
                        q: 1.2,
                        reason: "Reduce vocal muddiness"
                    ))
                }
            }
        }
        
        // Beat enhancement
        for beatAnalysis in beatAnalyses {
            if beatAnalysis.role == .kick {
                adjustments.append(FrequencyAdjustment(
                    trackIndex: beatAnalysis.track.index,
                    frequency: 60.0,
                    gain: 1.5,
                    q: 0.7,
                    reason: "Enhance kick fundamental"
                ))
            }
            
            if beatAnalysis.role == .snare {
                adjustments.append(FrequencyAdjustment(
                    trackIndex: beatAnalysis.track.index,
                    frequency: 200.0,
                    gain: 1.0,
                    q: 1.0,
                    reason: "Add snare body and impact"
                ))
            }
        }
        
        return adjustments
    }
    
    // MARK: - Dynamic Processing Optimization
    
    private func optimizeDynamicProcessing(vocalAnalyses: [TrackAnalysis],
                                          beatAnalyses: [TrackAnalysis],
                                          configuration: MixConfiguration) -> [DynamicAdjustment] {
        
        var adjustments: [DynamicAdjustment] = []
        
        // Vocal compression optimization
        for vocalAnalysis in vocalAnalyses {
            if shouldApplyCompression(analysis: vocalAnalysis) {
                let compressionSettings = calculateOptimalCompression(
                    analysis: vocalAnalysis,
                    configuration: configuration
                )
                
                adjustments.append(DynamicAdjustment(
                    trackIndex: vocalAnalysis.track.index,
                    type: .compression,
                    threshold: compressionSettings.threshold,
                    ratio: compressionSettings.ratio,
                    attack: compressionSettings.attack,
                    release: compressionSettings.release,
                    reason: "Optimize vocal dynamics for style"
                ))
            }
        }
        
        // Sidechain compression for clarity
        let sidechainSuggestion = volumeAnalyzer.analyzeMixBalance(
            vocalAnalysis: vocalAnalyses.map { $0.volumeAnalysis },
            beatAnalysis: beatAnalyses.map { $0.volumeAnalysis }
        ).sidechainSuggestion
        
        if let sidechain = sidechainSuggestion, sidechain.shouldApply {
            for vocalAnalysis in vocalAnalyses.filter({ $0.role == .leadVocal }) {
                adjustments.append(DynamicAdjustment(
                    trackIndex: vocalAnalysis.track.index,
                    type: .sidechain,
                    threshold: sidechain.threshold,
                    ratio: sidechain.ratio,
                    attack: 1.0,
                    release: 50.0,
                    reason: sidechain.reason
                ))
            }
        }
        
        return adjustments
    }
    
    // MARK: - Spatial Positioning
    
    private func optimizeSpatialPositioning(vocalTracks: [LogicProController.Track],
                                           beatTracks: [LogicProController.Track],
                                           configuration: MixConfiguration) -> [SpatialAdjustment] {
        
        var adjustments: [SpatialAdjustment] = []
        
        // Vocal positioning
        for (index, track) in vocalTracks.enumerated() {
            let role = determineVocalRole(track: track, volumeAnalysis: createEmptyVolumeAnalysis())
            
            switch role {
            case .leadVocal:
                adjustments.append(SpatialAdjustment(
                    trackIndex: track.index,
                    pan: 0.0,        // Center
                    width: 0.3,      // Narrow for focus
                    depth: 0.2,      // Minimal reverb
                    reason: "Lead vocal center positioning"
                ))
            case .harmonyVocal:
                let panPosition: Float = index % 2 == 0 ? -0.3 : 0.3
                adjustments.append(SpatialAdjustment(
                    trackIndex: track.index,
                    pan: panPosition,
                    width: 0.6,      // Wider for ambience
                    depth: 0.4,      // More reverb
                    reason: "Harmony vocal stereo spread"
                ))
            case .adLib:
                let panPosition: Float = Float.random(in: -0.8...0.8)
                adjustments.append(SpatialAdjustment(
                    trackIndex: track.index,
                    pan: panPosition,
                    width: 0.8,      // Wide for interest
                    depth: 0.6,      // Spacious
                    reason: "Ad-lib creative positioning"
                ))
            default:
                break
            }
        }
        
        return adjustments
    }
    
    // MARK: - Mix Quality Assessment
    
    private func calculateMixQualityScore(vocalAnalyses: [TrackAnalysis],
                                         beatAnalyses: [TrackAnalysis],
                                         mixBalance: VolumeAnalyzer.MixBalance) -> Float {
        
        var qualityFactors: [Float] = []
        
        // Factor 1: Vocal clarity (0.0-1.0)
        let vocalClarity = calculateVocalClarity(vocalAnalyses)
        qualityFactors.append(vocalClarity)
        
        // Factor 2: Mix balance (0.0-1.0)
        let balanceScore = calculateBalanceScore(mixBalance)
        qualityFactors.append(balanceScore)
        
        // Factor 3: Dynamic range (0.0-1.0)
        let dynamicScore = calculateDynamicScore(vocalAnalyses + beatAnalyses)
        qualityFactors.append(dynamicScore)
        
        // Factor 4: Frequency distribution (0.0-1.0)
        let frequencyScore = calculateFrequencyDistributionScore(vocalAnalyses + beatAnalyses)
        qualityFactors.append(frequencyScore)
        
        // Factor 5: Technical quality (0.0-1.0)
        let technicalScore = calculateTechnicalScore(vocalAnalyses + beatAnalyses)
        qualityFactors.append(technicalScore)
        
        // Weighted average
        let weights: [Float] = [0.3, 0.25, 0.2, 0.15, 0.1] // Vocal clarity is most important
        let weightedSum = zip(qualityFactors, weights).map { $0 * $1 }.reduce(0, +)
        
        return min(1.0, max(0.0, weightedSum))
    }
    
    // MARK: - Helper Functions
    
    private func identifyFrequencyConflicts(vocalAnalyses: [TrackAnalysis],
                                           beatAnalyses: [TrackAnalysis]) -> [VolumeAnalyzer.FrequencyConflict] {
        // This would use the existing frequency conflict detection from VolumeAnalyzer
        return volumeAnalyzer.analyzeMixBalance(
            vocalAnalysis: vocalAnalyses.map { $0.volumeAnalysis },
            beatAnalysis: beatAnalyses.map { $0.volumeAnalysis }
        ).frequencyConflicts
    }
    
    private func determineVocalRole(track: LogicProController.Track, 
                                   volumeAnalysis: VolumeAnalyzer.VolumeAnalysis) -> TrackRole {
        let name = track.name.lowercased()
        
        if name.contains("lead") || name.contains("main") || name.contains("verse") || name.contains("hook") {
            return .leadVocal
        } else if name.contains("harmony") || name.contains("backing") {
            return .harmonyVocal
        } else if name.contains("ad") || name.contains("lib") || name.contains("vocal fx") {
            return .adLib
        } else {
            // Default to lead if unclear
            return .leadVocal
        }
    }
    
    private func determineBeatRole(track: LogicProController.Track,
                                  volumeAnalysis: VolumeAnalyzer.VolumeAnalysis) -> TrackRole {
        let name = track.name.lowercased()
        
        if name.contains("kick") {
            return .kick
        } else if name.contains("snare") || name.contains("clap") {
            return .snare
        } else if name.contains("hat") || name.contains("cymbal") {
            return .hiHats
        } else if name.contains("bass") || name.contains("sub") {
            return .bass
        } else if name.contains("pad") || name.contains("string") {
            return .pad
        } else if name.contains("melody") || name.contains("lead") {
            return .melody
        } else {
            return .melody // Default
        }
    }
    
    private func calculateTrackImportance(role: TrackRole, 
                                         volumeAnalysis: VolumeAnalyzer.VolumeAnalysis) -> Float {
        let baseImportance: Float
        
        switch role {
        case .leadVocal: baseImportance = 1.0
        case .kick: baseImportance = 0.9
        case .snare: baseImportance = 0.8
        case .bass: baseImportance = 0.85
        case .melody: baseImportance = 0.7
        case .harmonyVocal: baseImportance = 0.6
        case .hiHats: baseImportance = 0.5
        case .adLib: baseImportance = 0.4
        case .pad: baseImportance = 0.3
        case .fx: baseImportance = 0.2
        }
        
        // Adjust based on loudness (louder = more important in current mix)
        let loudnessAdjustment = min(0.2, max(-0.2, (volumeAnalysis.lufs + 20) / 100))
        
        return max(0.1, min(1.0, baseImportance + loudnessAdjustment))
    }
    
    private func calculateTargetRatio(genreStyle: MixConfiguration.GenreStyle,
                                     vocalProminence: Float) -> Float {
        let baseRatio: Float
        
        switch genreStyle {
        case .hiphop: baseRatio = 3.0      // Vocals prominent
        case .trap: baseRatio = 2.0        // More beat-focused  
        case .rnb: baseRatio = 4.0         // Very vocal-centric
        case .pop: baseRatio = 3.5         // Balanced but vocal-forward
        case .drill: baseRatio = 1.5       // Beat-heavy
        case .melodicRap: baseRatio = 3.5  // Melody and vocals
        }
        
        // Adjust based on vocal prominence setting
        return baseRatio * (0.5 + vocalProminence)
    }
    
    private func calculateCombinedLUFS(_ analyses: [VolumeAnalyzer.VolumeAnalysis]) -> Float {
        let linearSum = analyses.map { pow(10, $0.lufs / 10) }.reduce(0, +)
        return 10 * log10(linearSum + 1e-10)
    }
    
    private func shouldApplyCompression(analysis: TrackAnalysis) -> Bool {
        return analysis.volumeAnalysis.dynamicProfile.loudnessRange > 8.0 || 
               analysis.volumeAnalysis.crestFactor > 12.0
    }
    
    private func calculateOptimalCompression(analysis: TrackAnalysis,
                                           configuration: MixConfiguration) -> (threshold: Float, ratio: Float, attack: Float, release: Float) {
        
        let rmsLevel = analysis.volumeAnalysis.rmsLevel
        let dynamicRange = analysis.volumeAnalysis.dynamicProfile.loudnessRange
        
        let threshold = rmsLevel - 4.0 - (configuration.dynamicPreservation * 6.0)
        let ratio = 2.0 + (1.0 - configuration.dynamicPreservation) * 4.0
        let attack: Float = analysis.role == .leadVocal ? 5.0 : 1.0
        let release = 50.0 + (dynamicRange * 2.0)
        
        return (threshold: threshold, ratio: ratio, attack: attack, release: release)
    }
    
    // Quality score calculation helpers
    private func calculateVocalClarity(_ analyses: [TrackAnalysis]) -> Float {
        let leadVocals = analyses.filter { $0.role == .leadVocal }
        guard !leadVocals.isEmpty else { return 0.5 }
        
        let clarityScores = leadVocals.map { analysis in
            analysis.volumeAnalysis.spectralBalance.presenceRatio * 2.0
        }
        return min(1.0, clarityScores.reduce(0, +) / Float(clarityScores.count))
    }
    
    private func calculateBalanceScore(_ mixBalance: VolumeAnalyzer.MixBalance) -> Float {
        let idealRatio: Float = 3.0
        let currentRatio = mixBalance.vocalToInstrumentalRatio
        let deviation = abs(currentRatio - idealRatio) / idealRatio
        return max(0.0, 1.0 - deviation)
    }
    
    private func calculateDynamicScore(_ analyses: [TrackAnalysis]) -> Float {
        let avgLRA = analyses.map { $0.volumeAnalysis.dynamicProfile.loudnessRange }.reduce(0, +) / Float(analyses.count)
        // Ideal LRA is around 8-12 dB
        let idealLRA: Float = 10.0
        let deviation = abs(avgLRA - idealLRA) / idealLRA
        return max(0.0, 1.0 - deviation)
    }
    
    private func calculateFrequencyDistributionScore(_ analyses: [TrackAnalysis]) -> Float {
        // Check if frequency spectrum is well-distributed
        let avgBalance = analyses.map { analysis in
            let balance = analysis.volumeAnalysis.spectralBalance
            // Ideal distribution: balanced across frequency ranges
            let distribution = [balance.lowEnergy, balance.lowMidEnergy, balance.midEnergy, 
                              balance.upperMidEnergy, balance.highEnergy, balance.airEnergy]
            let variance = calculateVariance(distribution)
            return max(0.0, 1.0 - (variance / 100.0)) // Normalize variance
        }.reduce(0, +) / Float(analyses.count)
        
        return avgBalance
    }
    
    private func calculateTechnicalScore(_ analyses: [TrackAnalysis]) -> Float {
        var technicalFactors: [Float] = []
        
        for analysis in analyses {
            // No clipping
            let noClipping: Float = analysis.volumeAnalysis.clippingPoints.isEmpty ? 1.0 : 0.0
            technicalFactors.append(noClipping)
            
            // Adequate headroom
            let headroomScore = min(1.0, max(0.0, analysis.volumeAnalysis.headroom / 6.0))
            technicalFactors.append(headroomScore)
        }
        
        return technicalFactors.reduce(0, +) / Float(max(technicalFactors.count, 1))
    }
    
    private func calculateVariance(_ values: [Float]) -> Float {
        let mean = values.reduce(0, +) / Float(values.count)
        let squaredDiffs = values.map { pow($0 - mean, 2) }
        return squaredDiffs.reduce(0, +) / Float(values.count)
    }
    
    private func generateMixingInsights(vocalAnalyses: [TrackAnalysis],
                                       beatAnalyses: [TrackAnalysis],
                                       mixBalance: VolumeAnalyzer.MixBalance) -> [String] {
        var insights: [String] = []
        
        // Vocal analysis insights
        let leadVocals = vocalAnalyses.filter { $0.role == .leadVocal }
        for vocal in leadVocals {
            if vocal.volumeAnalysis.lufs > -6.0 {
                insights.append("Lead vocal is very loud (may cause distortion)")
            }
            if vocal.volumeAnalysis.spectralBalance.presenceRatio < 0.2 {
                insights.append("Lead vocal lacks clarity - consider presence boost")
            }
            if vocal.volumeAnalysis.dynamicProfile.loudnessRange < 4.0 {
                insights.append("Lead vocal is over-compressed - consider gentler settings")
            }
        }
        
        // Mix balance insights  
        if mixBalance.vocalToInstrumentalRatio < 1.0 {
            insights.append("Vocals are buried in the mix - increase vocal levels")
        } else if mixBalance.vocalToInstrumentalRatio > 6.0 {
            insights.append("Vocals are too prominent - balance with instrumental")
        }
        
        // Frequency conflict insights
        if mixBalance.frequencyConflicts.count > 3 {
            insights.append("Multiple frequency conflicts detected - apply suggested EQ cuts")
        }
        
        // Sidechain insights
        if let sidechain = mixBalance.sidechainSuggestion, sidechain.shouldApply {
            insights.append("Sidechain compression recommended for vocal clarity")
        }
        
        return insights
    }
    
    // Helper functions
    private func createSimulatedBuffer() -> AVAudioPCMBuffer {
        let format = AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 2)!
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 1024)!
        buffer.frameLength = 1024
        return buffer
    }
    
    private func getDefaultPreset() -> VocalPreset {
        // Return a default preset for analysis
        return VocalPreset(
            id: UUID(),
            name: "Default",
            category: .clean,
            description: "Default preset for analysis",
            eqSettings: VocalPreset.EQSettings(
                highPassFreq: 80, lowShelfGain: 0, lowShelfFreq: 200,
                midFreq1: 1000, midGain1: 0, midQ1: 0.7,
                midFreq2: 3000, midGain2: 0, midQ2: 0.7,
                highShelfGain: 0, highShelfFreq: 10000,
                airBoostFreq: 14000, airBoostGain: 0
            ),
            compressionSettings: VocalPreset.CompressionSettings(
                threshold: -12, ratio: 3, attack: 5, release: 50,
                knee: 1, makeupGain: 3, mix: 0.6
            ),
            effectSettings: VocalPreset.EffectSettings(
                reverbAmount: 0.1, reverbType: "Room", reverbPreDelay: 5, reverbDecay: 1,
                delayAmount: 0, delayTime: "1/8", delayFeedback: 0,
                saturationAmount: 0, autotuneSpeed: 100, autotuneKey: nil, formantShift: 0
            ),
            mixSettings: VocalPreset.MixSettings(
                vocalLevel: 0, beatLevel: 0, sidechain: false, sidechainAmount: 0,
                stereoWidth: 0.3, pan: 0
            )
        )
    }
    
    private func createEmptyVolumeAnalysis() -> VolumeAnalyzer.VolumeAnalysis {
        return VolumeAnalyzer.VolumeAnalysis(
            peakLevel: -20, rmsLevel: -23, lufs: -18, crestFactor: 8,
            spectralBalance: VolumeAnalyzer.SpectralBalance(
                lowEnergy: -30, lowMidEnergy: -25, midEnergy: -20,
                upperMidEnergy: -22, highEnergy: -28, airEnergy: -35, totalEnergy: -18
            ),
            perceivedLoudness: -20, headroom: 20, clippingPoints: [],
            dynamicProfile: VolumeAnalyzer.DynamicProfile(
                shortTermLoudness: [], momentaryLoudness: [], loudnessRange: 8,
                gateThreshold: -70, peakToPeak: 15, averageDynamic: -20
            )
        )
    }
    
    // MARK: - Public Application Methods
    
    public func applyOptimalMixSettings(_ settings: OptimalMixSettings) {
        // Apply vocal level adjustments
        for (trackIndex, gainAdjustment) in settings.vocalLevels {
            let currentVolume = logicController.getAllTracks()[trackIndex].volume
            logicController.setTrackVolume(trackIndex, volume: currentVolume + gainAdjustment)
        }
        
        // Apply beat level adjustments
        for (trackIndex, gainAdjustment) in settings.beatLevels {
            let currentVolume = logicController.getAllTracks()[trackIndex].volume
            logicController.setTrackVolume(trackIndex, volume: currentVolume + gainAdjustment)
        }
        
        // Apply frequency adjustments (would need EQ plugin insertion/adjustment)
        for adjustment in settings.frequencyAdjustments {
            // Insert EQ if not present, adjust parameters
            logicController.insertPlugin(trackIndex: adjustment.trackIndex, 
                                       pluginName: "Channel EQ", position: 0)
            // Apply EQ settings...
        }
        
        // Apply dynamic adjustments  
        for adjustment in settings.dynamicAdjustments {
            switch adjustment.type {
            case .compression:
                logicController.insertPlugin(trackIndex: adjustment.trackIndex,
                                           pluginName: "Compressor", position: 1)
                // Apply compression settings...
            case .sidechain:
                // Setup sidechain compression...
                break
            default:
                break
            }
        }
        
        // Apply spatial adjustments
        for adjustment in settings.spatialAdjustments {
            logicController.setTrackPan(adjustment.trackIndex, pan: adjustment.pan)
            // Apply width and depth settings...
        }
    }
}