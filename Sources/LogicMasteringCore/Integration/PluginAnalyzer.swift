import Foundation
import AudioUnit
import CoreAudio

public class PluginAnalyzer {
    
    public struct PluginAnalysis {
        public let pluginName: String
        public let manufacturer: String
        public let currentParameters: [String: Float]
        public let suggestedParameters: [String: Float]
        public let parameterEffects: [ParameterEffect]
        public let overallHealth: PluginHealth
        public let recommendations: [String]
    }
    
    public struct ParameterEffect {
        public let parameterName: String
        public let currentValue: Float
        public let suggestedValue: Float
        public let impact: ParameterImpact
        public let reason: String
    }
    
    public enum ParameterImpact {
        case critical    // Major impact on sound quality
        case moderate    // Noticeable impact 
        case minor       // Subtle improvement
        case neutral     // No change needed
    }
    
    public enum PluginHealth {
        case optimal     // Working perfectly
        case good        // Minor adjustments needed
        case problematic // Significant issues
        case harmful     // Actually degrading sound
    }
    
    private let logicController: LogicProController
    private let volumeAnalyzer: VolumeAnalyzer
    
    public init() {
        self.logicController = LogicProController()
        self.volumeAnalyzer = VolumeAnalyzer()
    }
    
    // MARK: - Comprehensive Plugin Analysis
    
    public func analyzeAllPluginsOnTrack(_ trackIndex: Int, 
                                        preset: VocalPreset,
                                        volumeAnalysis: VolumeAnalyzer.VolumeAnalysis) -> [PluginAnalysis] {
        let plugins = logicController.getPluginsForTrack(trackIndex)
        var analyses: [PluginAnalysis] = []
        
        for (pluginIndex, plugin) in plugins.enumerated() {
            let analysis = analyzePlugin(
                plugin: plugin,
                trackIndex: trackIndex,
                pluginIndex: pluginIndex,
                preset: preset,
                volumeAnalysis: volumeAnalysis
            )
            analyses.append(analysis)
        }
        
        return analyses
    }
    
    private func analyzePlugin(plugin: LogicProController.Plugin,
                             trackIndex: Int,
                             pluginIndex: Int,
                             preset: VocalPreset,
                             volumeAnalysis: VolumeAnalyzer.VolumeAnalysis) -> PluginAnalysis {
        
        switch plugin.name {
        case "Channel EQ":
            return analyzeChannelEQ(trackIndex: trackIndex, pluginIndex: pluginIndex, 
                                  preset: preset, volumeAnalysis: volumeAnalysis)
        case "Compressor":
            return analyzeCompressor(trackIndex: trackIndex, pluginIndex: pluginIndex,
                                   preset: preset, volumeAnalysis: volumeAnalysis)
        case "ChromaVerb":
            return analyzeChromeVerb(trackIndex: trackIndex, pluginIndex: pluginIndex,
                                   preset: preset, volumeAnalysis: volumeAnalysis)
        case "Echo", "Tape Delay":
            return analyzeDelay(trackIndex: trackIndex, pluginIndex: pluginIndex,
                              preset: preset, volumeAnalysis: volumeAnalysis)
        case "DeEsser":
            return analyzeDeEsser(trackIndex: trackIndex, pluginIndex: pluginIndex,
                                preset: preset, volumeAnalysis: volumeAnalysis)
        case "Multipressor":
            return analyzeMultipressor(trackIndex: trackIndex, pluginIndex: pluginIndex,
                                     preset: preset, volumeAnalysis: volumeAnalysis)
        case "Adaptive Limiter":
            return analyzeLimiter(trackIndex: trackIndex, pluginIndex: pluginIndex,
                                preset: preset, volumeAnalysis: volumeAnalysis)
        default:
            return analyzeGenericPlugin(plugin: plugin, trackIndex: trackIndex,
                                      pluginIndex: pluginIndex, preset: preset,
                                      volumeAnalysis: volumeAnalysis)
        }
    }
    
    // MARK: - Specific Plugin Analyzers
    
    private func analyzeChannelEQ(trackIndex: Int, pluginIndex: Int, 
                                 preset: VocalPreset, 
                                 volumeAnalysis: VolumeAnalyzer.VolumeAnalysis) -> PluginAnalysis {
        
        var currentParams: [String: Float] = [:]
        var suggestedParams: [String: Float] = [:]
        var parameterEffects: [ParameterEffect] = []
        var recommendations: [String] = []
        
        let spectralBalance = volumeAnalysis.spectralBalance
        
        // Analyze high-pass filter
        let currentHighPass = getCurrentParameter(trackIndex: trackIndex, pluginIndex: pluginIndex, 
                                                parameter: "highpass_freq") ?? 0.0
        let suggestedHighPass = calculateOptimalHighPass(spectralBalance: spectralBalance, 
                                                        preset: preset)
        
        currentParams["highpass_freq"] = currentHighPass
        suggestedParams["highpass_freq"] = suggestedHighPass
        
        if abs(currentHighPass - suggestedHighPass) > 10.0 {
            parameterEffects.append(ParameterEffect(
                parameterName: "High-pass Filter",
                currentValue: currentHighPass,
                suggestedValue: suggestedHighPass,
                impact: abs(currentHighPass - suggestedHighPass) > 50 ? .critical : .moderate,
                reason: suggestedHighPass > currentHighPass ? 
                    "Remove low-end mud and rumble" : 
                    "Preserve vocal warmth"
            ))
        }
        
        // Analyze low-mid range (200-500Hz)
        let currentLowMidGain = getCurrentParameter(trackIndex: trackIndex, pluginIndex: pluginIndex,
                                                   parameter: "low_mid_gain") ?? 0.0
        let suggestedLowMidGain = calculateOptimalLowMidGain(spectralBalance: spectralBalance)
        
        currentParams["low_mid_gain"] = currentLowMidGain
        suggestedParams["low_mid_gain"] = suggestedLowMidGain
        
        if abs(currentLowMidGain - suggestedLowMidGain) > 1.0 {
            parameterEffects.append(ParameterEffect(
                parameterName: "Low-Mid EQ",
                currentValue: currentLowMidGain,
                suggestedValue: suggestedLowMidGain,
                impact: .moderate,
                reason: suggestedLowMidGain < 0 ? "Reduce muddiness" : "Add vocal body"
            ))
        }
        
        // Analyze presence range (2-5kHz)
        let currentPresenceGain = getCurrentParameter(trackIndex: trackIndex, pluginIndex: pluginIndex,
                                                     parameter: "presence_gain") ?? 0.0
        let suggestedPresenceGain = calculateOptimalPresenceGain(spectralBalance: spectralBalance, 
                                                               preset: preset)
        
        currentParams["presence_gain"] = currentPresenceGain
        suggestedParams["presence_gain"] = suggestedPresenceGain
        
        if abs(currentPresenceGain - suggestedPresenceGain) > 1.0 {
            parameterEffects.append(ParameterEffect(
                parameterName: "Presence",
                currentValue: currentPresenceGain,
                suggestedValue: suggestedPresenceGain,
                impact: .critical,
                reason: "Optimize vocal clarity and cut-through"
            ))
        }
        
        // Analyze air/brightness (8kHz+)
        let currentAirGain = getCurrentParameter(trackIndex: trackIndex, pluginIndex: pluginIndex,
                                               parameter: "air_gain") ?? 0.0
        let suggestedAirGain = calculateOptimalAirGain(spectralBalance: spectralBalance, 
                                                      preset: preset)
        
        currentParams["air_gain"] = currentAirGain
        suggestedParams["air_gain"] = suggestedAirGain
        
        if abs(currentAirGain - suggestedAirGain) > 1.0 {
            parameterEffects.append(ParameterEffect(
                parameterName: "Air/Brightness",
                currentValue: currentAirGain,
                suggestedValue: suggestedAirGain,
                impact: .moderate,
                reason: suggestedAirGain > currentAirGain ? 
                    "Add vocal breathiness and openness" : 
                    "Reduce harshness"
            ))
        }
        
        // Generate overall recommendations
        if spectralBalance.lowMidRatio > 0.3 {
            recommendations.append("Significant low-mid buildup detected - apply cuts around 300-400Hz")
        }
        if spectralBalance.presenceRatio < 0.2 {
            recommendations.append("Vocals lack presence - boost 3-5kHz range")
        }
        if spectralBalance.brightnessRatio > 0.4 {
            recommendations.append("Excessive brightness - consider gentle high-frequency roll-off")
        }
        
        // Calculate overall health
        let parameterDeviations = parameterEffects.map { abs($0.currentValue - $0.suggestedValue) }
        let avgDeviation = parameterDeviations.reduce(0, +) / Float(max(parameterDeviations.count, 1))
        
        let health: PluginHealth
        if avgDeviation < 1.0 {
            health = .optimal
        } else if avgDeviation < 3.0 {
            health = .good
        } else if avgDeviation < 6.0 {
            health = .problematic
        } else {
            health = .harmful
        }
        
        return PluginAnalysis(
            pluginName: "Channel EQ",
            manufacturer: "Apple",
            currentParameters: currentParams,
            suggestedParameters: suggestedParams,
            parameterEffects: parameterEffects,
            overallHealth: health,
            recommendations: recommendations
        )
    }
    
    private func analyzeCompressor(trackIndex: Int, pluginIndex: Int,
                                  preset: VocalPreset,
                                  volumeAnalysis: VolumeAnalyzer.VolumeAnalysis) -> PluginAnalysis {
        
        var currentParams: [String: Float] = [:]
        var suggestedParams: [String: Float] = [:]
        var parameterEffects: [ParameterEffect] = []
        var recommendations: [String] = []
        
        // Analyze threshold setting
        let currentThreshold = getCurrentParameter(trackIndex: trackIndex, pluginIndex: pluginIndex,
                                                 parameter: "threshold") ?? -20.0
        let suggestedThreshold = calculateOptimalThreshold(
            rmsLevel: volumeAnalysis.rmsLevel,
            crestFactor: volumeAnalysis.crestFactor,
            preset: preset
        )
        
        currentParams["threshold"] = currentThreshold
        suggestedParams["threshold"] = suggestedThreshold
        
        if abs(currentThreshold - suggestedThreshold) > 2.0 {
            parameterEffects.append(ParameterEffect(
                parameterName: "Threshold",
                currentValue: currentThreshold,
                suggestedValue: suggestedThreshold,
                impact: .critical,
                reason: suggestedThreshold > currentThreshold ? 
                    "Reduce over-compression" : 
                    "Increase dynamic control"
            ))
        }
        
        // Analyze ratio setting
        let currentRatio = getCurrentParameter(trackIndex: trackIndex, pluginIndex: pluginIndex,
                                             parameter: "ratio") ?? 4.0
        let suggestedRatio = calculateOptimalRatio(
            dynamicProfile: volumeAnalysis.dynamicProfile,
            preset: preset
        )
        
        currentParams["ratio"] = currentRatio
        suggestedParams["ratio"] = suggestedRatio
        
        if abs(currentRatio - suggestedRatio) > 0.5 {
            parameterEffects.append(ParameterEffect(
                parameterName: "Ratio",
                currentValue: currentRatio,
                suggestedValue: suggestedRatio,
                impact: .moderate,
                reason: "Optimize compression intensity for vocal style"
            ))
        }
        
        // Analyze attack time
        let currentAttack = getCurrentParameter(trackIndex: trackIndex, pluginIndex: pluginIndex,
                                              parameter: "attack") ?? 5.0
        let suggestedAttack = calculateOptimalAttack(
            dynamicProfile: volumeAnalysis.dynamicProfile,
            preset: preset
        )
        
        currentParams["attack"] = currentAttack
        suggestedParams["attack"] = suggestedAttack
        
        if abs(currentAttack - suggestedAttack) > 2.0 {
            parameterEffects.append(ParameterEffect(
                parameterName: "Attack Time",
                currentValue: currentAttack,
                suggestedValue: suggestedAttack,
                impact: .moderate,
                reason: suggestedAttack < currentAttack ? 
                    "Faster attack for better transient control" : 
                    "Preserve vocal transients"
            ))
        }
        
        // Analyze release time
        let currentRelease = getCurrentParameter(trackIndex: trackIndex, pluginIndex: pluginIndex,
                                               parameter: "release") ?? 50.0
        let suggestedRelease = calculateOptimalRelease(
            dynamicProfile: volumeAnalysis.dynamicProfile,
            preset: preset
        )
        
        currentParams["release"] = currentRelease
        suggestedParams["release"] = suggestedRelease
        
        // Generate recommendations based on analysis
        if volumeAnalysis.crestFactor < 6.0 {
            recommendations.append("Low crest factor detected - vocal may be over-compressed")
        }
        if volumeAnalysis.dynamicProfile.loudnessRange < 4.0 {
            recommendations.append("Very low loudness range - consider gentler compression")
        }
        if volumeAnalysis.dynamicProfile.peakToPeak > 20.0 {
            recommendations.append("High peak-to-peak variation - increase compression ratio")
        }
        
        // Calculate health based on dynamic range preservation
        let health: PluginHealth
        if volumeAnalysis.dynamicProfile.loudnessRange > 8.0 {
            health = .optimal
        } else if volumeAnalysis.dynamicProfile.loudnessRange > 4.0 {
            health = .good
        } else if volumeAnalysis.dynamicProfile.loudnessRange > 2.0 {
            health = .problematic
        } else {
            health = .harmful
        }
        
        return PluginAnalysis(
            pluginName: "Compressor",
            manufacturer: "Apple",
            currentParameters: currentParams,
            suggestedParameters: suggestedParams,
            parameterEffects: parameterEffects,
            overallHealth: health,
            recommendations: recommendations
        )
    }
    
    private func analyzeChromeVerb(trackIndex: Int, pluginIndex: Int,
                                  preset: VocalPreset,
                                  volumeAnalysis: VolumeAnalyzer.VolumeAnalysis) -> PluginAnalysis {
        
        var currentParams: [String: Float] = [:]
        var suggestedParams: [String: Float] = [:]
        var parameterEffects: [ParameterEffect] = []
        var recommendations: [String] = []
        
        // Analyze reverb amount
        let currentAmount = getCurrentParameter(trackIndex: trackIndex, pluginIndex: pluginIndex,
                                              parameter: "mix") ?? 20.0
        let suggestedAmount = calculateOptimalReverbAmount(
            spectralBalance: volumeAnalysis.spectralBalance,
            preset: preset
        )
        
        currentParams["mix"] = currentAmount
        suggestedParams["mix"] = suggestedAmount
        
        if abs(currentAmount - suggestedAmount) > 5.0 {
            parameterEffects.append(ParameterEffect(
                parameterName: "Reverb Amount",
                currentValue: currentAmount,
                suggestedValue: suggestedAmount,
                impact: .moderate,
                reason: suggestedAmount < currentAmount ? 
                    "Reduce reverb for clarity" : 
                    "Add depth and dimension"
            ))
        }
        
        // Analyze pre-delay
        let currentPreDelay = getCurrentParameter(trackIndex: trackIndex, pluginIndex: pluginIndex,
                                                parameter: "predelay") ?? 10.0
        let suggestedPreDelay = calculateOptimalPreDelay(preset: preset)
        
        currentParams["predelay"] = currentPreDelay
        suggestedParams["predelay"] = suggestedPreDelay
        
        // Generate recommendations
        if volumeAnalysis.spectralBalance.midEnergy > volumeAnalysis.spectralBalance.upperMidEnergy {
            recommendations.append("Vocal lacks clarity - reduce reverb or increase pre-delay")
        }
        
        let health: PluginHealth = currentAmount > 50 ? .problematic : .good
        
        return PluginAnalysis(
            pluginName: "ChromaVerb",
            manufacturer: "Apple",
            currentParameters: currentParams,
            suggestedParameters: suggestedParams,
            parameterEffects: parameterEffects,
            overallHealth: health,
            recommendations: recommendations
        )
    }
    
    private func analyzeDelay(trackIndex: Int, pluginIndex: Int,
                            preset: VocalPreset,
                            volumeAnalysis: VolumeAnalyzer.VolumeAnalysis) -> PluginAnalysis {
        
        var currentParams: [String: Float] = [:]
        var suggestedParams: [String: Float] = [:]
        var parameterEffects: [ParameterEffect] = []
        var recommendations: [String] = []
        
        let currentAmount = getCurrentParameter(trackIndex: trackIndex, pluginIndex: pluginIndex,
                                              parameter: "mix") ?? 15.0
        let suggestedAmount = preset.effectSettings.delayAmount * 100
        
        currentParams["mix"] = currentAmount
        suggestedParams["mix"] = suggestedAmount
        
        if abs(currentAmount - suggestedAmount) > 10.0 {
            parameterEffects.append(ParameterEffect(
                parameterName: "Delay Amount",
                currentValue: currentAmount,
                suggestedValue: suggestedAmount,
                impact: .minor,
                reason: "Optimize delay level for vocal style"
            ))
        }
        
        let health: PluginHealth = .good
        
        return PluginAnalysis(
            pluginName: "Echo/Delay",
            manufacturer: "Apple",
            currentParameters: currentParams,
            suggestedParameters: suggestedParams,
            parameterEffects: parameterEffects,
            overallHealth: health,
            recommendations: recommendations
        )
    }
    
    private func analyzeDeEsser(trackIndex: Int, pluginIndex: Int,
                               preset: VocalPreset,
                               volumeAnalysis: VolumeAnalyzer.VolumeAnalysis) -> PluginAnalysis {
        
        var currentParams: [String: Float] = [:]
        var suggestedParams: [String: Float] = [:]
        var parameterEffects: [ParameterEffect] = []
        var recommendations: [String] = []
        
        // Analyze sibilance in the vocal
        let sibilanceLevel = volumeAnalysis.spectralBalance.highEnergy
        let suggestedStrength = calculateDeEsserStrength(sibilanceLevel: sibilanceLevel)
        
        let currentStrength = getCurrentParameter(trackIndex: trackIndex, pluginIndex: pluginIndex,
                                                parameter: "strength") ?? 3.0
        
        currentParams["strength"] = currentStrength
        suggestedParams["strength"] = suggestedStrength
        
        if abs(currentStrength - suggestedStrength) > 1.0 {
            parameterEffects.append(ParameterEffect(
                parameterName: "De-esser Strength",
                currentValue: currentStrength,
                suggestedValue: suggestedStrength,
                impact: .moderate,
                reason: "Control sibilance without dulling vocals"
            ))
        }
        
        if sibilanceLevel > -10.0 {
            recommendations.append("High sibilance detected - de-esser recommended")
        }
        
        let health: PluginHealth = sibilanceLevel > -5.0 ? .good : .optimal
        
        return PluginAnalysis(
            pluginName: "DeEsser",
            manufacturer: "Apple", 
            currentParameters: currentParams,
            suggestedParameters: suggestedParams,
            parameterEffects: parameterEffects,
            overallHealth: health,
            recommendations: recommendations
        )
    }
    
    private func analyzeMultipressor(trackIndex: Int, pluginIndex: Int,
                                   preset: VocalPreset,
                                   volumeAnalysis: VolumeAnalyzer.VolumeAnalysis) -> PluginAnalysis {
        
        // Complex multiband analysis would go here
        return PluginAnalysis(
            pluginName: "Multipressor",
            manufacturer: "Apple",
            currentParameters: [:],
            suggestedParameters: [:],
            parameterEffects: [],
            overallHealth: .good,
            recommendations: ["Multiband compression analysis not yet implemented"]
        )
    }
    
    private func analyzeLimiter(trackIndex: Int, pluginIndex: Int,
                              preset: VocalPreset,
                              volumeAnalysis: VolumeAnalyzer.VolumeAnalysis) -> PluginAnalysis {
        
        var recommendations: [String] = []
        
        if volumeAnalysis.peakLevel > -1.0 {
            recommendations.append("Peak level too high - increase limiter strength")
        }
        if volumeAnalysis.lufs > -6.0 {
            recommendations.append("Excessive limiting detected - may cause distortion")
        }
        
        let health: PluginHealth = volumeAnalysis.peakLevel > -0.1 ? .problematic : .good
        
        return PluginAnalysis(
            pluginName: "Adaptive Limiter",
            manufacturer: "Apple",
            currentParameters: [:],
            suggestedParameters: [:],
            parameterEffects: [],
            overallHealth: health,
            recommendations: recommendations
        )
    }
    
    private func analyzeGenericPlugin(plugin: LogicProController.Plugin,
                                     trackIndex: Int, pluginIndex: Int,
                                     preset: VocalPreset,
                                     volumeAnalysis: VolumeAnalyzer.VolumeAnalysis) -> PluginAnalysis {
        
        return PluginAnalysis(
            pluginName: plugin.name,
            manufacturer: plugin.manufacturer,
            currentParameters: [:],
            suggestedParameters: [:],
            parameterEffects: [],
            overallHealth: .good,
            recommendations: ["Generic plugin analysis - specific optimization not available"]
        )
    }
    
    // MARK: - Parameter Calculation Functions
    
    private func calculateOptimalHighPass(spectralBalance: VolumeAnalyzer.SpectralBalance, 
                                        preset: VocalPreset) -> Float {
        // More low energy = higher high-pass frequency
        let baseFreq = preset.eqSettings.highPassFreq
        let lowEnergyFactor = max(0, spectralBalance.lowEnergy + 40) / 40 // Normalize
        return baseFreq + (lowEnergyFactor * 30) // Up to 30Hz adjustment
    }
    
    private func calculateOptimalLowMidGain(spectralBalance: VolumeAnalyzer.SpectralBalance) -> Float {
        // Cut if too much low-mid energy
        let excessEnergy = spectralBalance.lowMidRatio - 0.25 // Target 25%
        return -(excessEnergy * 12) // Up to -3dB cut
    }
    
    private func calculateOptimalPresenceGain(spectralBalance: VolumeAnalyzer.SpectralBalance,
                                            preset: VocalPreset) -> Float {
        let targetPresence = getTargetPresenceForPreset(preset)
        let currentPresence = spectralBalance.presenceRatio
        let difference = targetPresence - currentPresence
        return difference * 8 // Up to ±2dB adjustment
    }
    
    private func calculateOptimalAirGain(spectralBalance: VolumeAnalyzer.SpectralBalance,
                                       preset: VocalPreset) -> Float {
        let targetBrightness = getTargetBrightnessForPreset(preset)
        let currentBrightness = spectralBalance.brightnessRatio
        let difference = targetBrightness - currentBrightness
        return difference * 6 // Up to ±1.5dB adjustment
    }
    
    private func calculateOptimalThreshold(rmsLevel: Float, crestFactor: Float, 
                                         preset: VocalPreset) -> Float {
        // Base threshold on RMS level and desired compression amount
        let baseThreshold = rmsLevel - 6.0 // Start 6dB above RMS
        let compressionIntensity = getCompressionIntensityForPreset(preset)
        return baseThreshold - (compressionIntensity * 4) // Adjust based on style
    }
    
    private func calculateOptimalRatio(dynamicProfile: VolumeAnalyzer.DynamicProfile,
                                     preset: VocalPreset) -> Float {
        // Higher LRA = lower ratio needed
        let lraFactor = min(dynamicProfile.loudnessRange / 12.0, 1.0)
        let baseRatio = preset.compressionSettings.ratio
        return baseRatio * (1.0 - lraFactor * 0.3) // Adjust by up to 30%
    }
    
    private func calculateOptimalAttack(dynamicProfile: VolumeAnalyzer.DynamicProfile,
                                      preset: VocalPreset) -> Float {
        // Faster attack for percussive content
        let peakFactor = min(dynamicProfile.peakToPeak / 30.0, 1.0)
        let baseAttack = preset.compressionSettings.attack
        return baseAttack * (1.0 - peakFactor * 0.5) // Up to 50% faster
    }
    
    private func calculateOptimalRelease(dynamicProfile: VolumeAnalyzer.DynamicProfile,
                                       preset: VocalPreset) -> Float {
        // Longer release for sustained content
        let sustainFactor = 1.0 - min(dynamicProfile.loudnessRange / 20.0, 1.0)
        let baseRelease = preset.compressionSettings.release
        return baseRelease * (1.0 + sustainFactor * 0.5) // Up to 50% longer
    }
    
    private func calculateOptimalReverbAmount(spectralBalance: VolumeAnalyzer.SpectralBalance,
                                            preset: VocalPreset) -> Float {
        // Less reverb if vocal lacks clarity
        let clarityFactor = spectralBalance.presenceRatio / spectralBalance.lowMidRatio
        let baseAmount = preset.effectSettings.reverbAmount * 100
        return baseAmount * min(clarityFactor, 1.2) // Up to 20% more if clear
    }
    
    private func calculateOptimalPreDelay(preset: VocalPreset) -> Float {
        return preset.effectSettings.reverbPreDelay
    }
    
    private func calculateDeEsserStrength(sibilanceLevel: Float) -> Float {
        // More sibilance = stronger de-essing
        let sibilanceFactor = max(0, sibilanceLevel + 20) / 20 // Normalize
        return 2.0 + (sibilanceFactor * 4) // 2-6 range
    }
    
    // MARK: - Preset Analysis Helpers
    
    private func getTargetPresenceForPreset(_ preset: VocalPreset) -> Float {
        switch preset.category {
        case .travisScott: return 0.15
        case .lilUziVert: return 0.35
        case .drake: return 0.25
        case .bright: return 0.40
        case .aggressive: return 0.45
        default: return 0.25
        }
    }
    
    private func getTargetBrightnessForPreset(_ preset: VocalPreset) -> Float {
        switch preset.category {
        case .travisScott: return 0.20
        case .lilUziVert: return 0.45
        case .bright: return 0.50
        case .warm: return 0.25
        default: return 0.35
        }
    }
    
    private func getCompressionIntensityForPreset(_ preset: VocalPreset) -> Float {
        switch preset.category {
        case .travisScott: return 0.8
        case .aggressive: return 0.9
        case .future: return 0.85
        case .clean: return 0.3
        default: return 0.6
        }
    }
    
    // MARK: - Parameter Retrieval
    
    private func getCurrentParameter(trackIndex: Int, pluginIndex: Int, parameter: String) -> Float? {
        // In a real implementation, this would read the actual parameter value from Logic
        // For now, return a simulated value
        return Float.random(in: -10...10)
    }
    
    // MARK: - Plugin Parameter Application
    
    public func applyOptimizedParameters(analyses: [PluginAnalysis], trackIndex: Int) {
        for (pluginIndex, analysis) in analyses.enumerated() {
            for (paramName, value) in analysis.suggestedParameters {
                logicController.setPluginParameter(
                    trackIndex: trackIndex,
                    pluginIndex: pluginIndex,
                    parameter: paramName,
                    value: value
                )
            }
        }
    }
}