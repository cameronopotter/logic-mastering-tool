import Foundation
import Accelerate
import AVFoundation

public class VolumeAnalyzer {
    
    public struct VolumeAnalysis {
        public let peakLevel: Float        // Peak in dBFS
        public let rmsLevel: Float         // RMS in dBFS  
        public let lufs: Float            // Loudness units
        public let crestFactor: Float     // Dynamic range indicator
        public let spectralBalance: SpectralBalance
        public let perceivedLoudness: Float // Psychoacoustic loudness
        public let headroom: Float        // Available headroom
        public let clippingPoints: [TimeInterval] // Clipping locations
        public let dynamicProfile: DynamicProfile
    }
    
    public struct SpectralBalance {
        public let lowEnergy: Float       // 20-250 Hz
        public let lowMidEnergy: Float    // 250-500 Hz  
        public let midEnergy: Float       // 500-2k Hz
        public let upperMidEnergy: Float  // 2k-5k Hz
        public let highEnergy: Float      // 5k-10k Hz
        public let airEnergy: Float       // 10k+ Hz
        public let totalEnergy: Float
        
        public var lowMidRatio: Float { lowMidEnergy / totalEnergy }
        public var presenceRatio: Float { upperMidEnergy / totalEnergy }
        public var brightnessRatio: Float { (highEnergy + airEnergy) / totalEnergy }
    }
    
    public struct DynamicProfile {
        public let shortTermLoudness: [Float]  // 3 second windows
        public let momentaryLoudness: [Float]  // 400ms windows  
        public let loudnessRange: Float        // LRA
        public let gateThreshold: Float        // Gating level
        public let peakToPeak: Float          // Maximum dynamic swing
        public let averageDynamic: Float       // Average dynamic level
    }
    
    public struct MixBalance {
        public let vocalToInstrumentalRatio: Float
        public let vocalPresence: Float
        public let instrumentalMask: Float
        public let frequencyConflicts: [FrequencyConflict]
        public let recommendedVocalLevel: Float
        public let recommendedBeatLevel: Float
        public let sidechainSuggestion: SidechainSuggestion?
    }
    
    public struct FrequencyConflict {
        public let frequency: Float
        public let severity: Float
        public let trackA: String
        public let trackB: String
        public let suggestion: String
    }
    
    public struct SidechainSuggestion {
        public let shouldApply: Bool
        public let threshold: Float
        public let ratio: Float
        public let amount: Float
        public let reason: String
    }
    
    private let fftSetup: vDSP_DFT_Setup
    private let fftLength = 4096
    private var window: [Float]
    private let sampleRate: Float
    
    public init(sampleRate: Float = 44100.0) {
        self.sampleRate = sampleRate
        guard let setup = vDSP_DFT_zrop_CreateSetup(nil, vDSP_Length(fftLength), .FORWARD) else {
            fatalError("Failed to create FFT setup")
        }
        self.fftSetup = setup
        self.window = VolumeAnalyzer.createHannWindow(size: fftLength)
    }
    
    deinit {
        vDSP_DFT_DestroySetup(fftSetup)
    }
    
    // MARK: - Comprehensive Volume Analysis
    
    public func analyzeTrackVolume(_ buffer: AVAudioPCMBuffer, 
                                  trackName: String) -> VolumeAnalysis {
        guard let channelData = buffer.floatChannelData else {
            return createEmptyAnalysis()
        }
        
        let frameLength = Int(buffer.frameLength)
        let channelCount = Int(buffer.format.channelCount)
        
        let leftChannel = Array(UnsafeBufferPointer(start: channelData[0], count: frameLength))
        let rightChannel = channelCount > 1 ? 
            Array(UnsafeBufferPointer(start: channelData[1], count: frameLength)) : leftChannel
        
        // Peak analysis
        let peakLevel = calculatePeakLevel(leftChannel, rightChannel)
        
        // RMS analysis  
        let rmsLevel = calculateRMSLevel(leftChannel, rightChannel)
        
        // LUFS analysis (EBU R128)
        let lufs = calculateIntegratedLUFS(leftChannel, rightChannel)
        
        // Crest factor (dynamic range indicator)
        let crestFactor = peakLevel - rmsLevel
        
        // Spectral balance analysis
        let spectralBalance = analyzeSpectralBalance(leftChannel, rightChannel)
        
        // Psychoacoustic loudness
        let perceivedLoudness = calculatePerceivedLoudness(spectralBalance)
        
        // Headroom calculation
        let headroom = 0.0 - peakLevel // dBFS headroom
        
        // Clipping detection
        let clippingPoints = detectClipping(leftChannel, rightChannel)
        
        // Dynamic profile over time
        let dynamicProfile = analyzeDynamicProfile(leftChannel, rightChannel)
        
        return VolumeAnalysis(
            peakLevel: peakLevel,
            rmsLevel: rmsLevel,
            lufs: lufs,
            crestFactor: crestFactor,
            spectralBalance: spectralBalance,
            perceivedLoudness: perceivedLoudness,
            headroom: headroom,
            clippingPoints: clippingPoints,
            dynamicProfile: dynamicProfile
        )
    }
    
    // MARK: - Mix Balance Analysis
    
    public func analyzeMixBalance(vocalAnalysis: [VolumeAnalysis],
                                 beatAnalysis: [VolumeAnalysis]) -> MixBalance {
        
        let totalVocalLUFS = calculateCombinedLUFS(vocalAnalysis)
        let totalBeatLUFS = calculateCombinedLUFS(beatAnalysis)
        
        // Calculate vocal to instrumental ratio
        let vocalToInstrumentalRatio = totalVocalLUFS - totalBeatLUFS
        
        // Analyze vocal presence in mix
        let vocalPresence = calculateVocalPresence(vocalAnalysis, beatAnalysis)
        
        // Detect instrumental masking of vocals
        let instrumentalMask = calculateInstrumentalMasking(vocalAnalysis, beatAnalysis)
        
        // Find frequency conflicts
        let frequencyConflicts = detectFrequencyConflicts(vocalAnalysis, beatAnalysis)
        
        // Calculate optimal levels
        let (recommendedVocalLevel, recommendedBeatLevel) = calculateOptimalLevels(
            vocalAnalysis: vocalAnalysis,
            beatAnalysis: beatAnalysis,
            targetLUFS: -14.0
        )
        
        // Analyze sidechain needs
        let sidechainSuggestion = analyzeSidechainNeeds(vocalAnalysis, beatAnalysis)
        
        return MixBalance(
            vocalToInstrumentalRatio: vocalToInstrumentalRatio,
            vocalPresence: vocalPresence,
            instrumentalMask: instrumentalMask,
            frequencyConflicts: frequencyConflicts,
            recommendedVocalLevel: recommendedVocalLevel,
            recommendedBeatLevel: recommendedBeatLevel,
            sidechainSuggestion: sidechainSuggestion
        )
    }
    
    // MARK: - Spectral Balance Analysis
    
    private func analyzeSpectralBalance(_ left: [Float], _ right: [Float]) -> SpectralBalance {
        let spectrum = performDetailedFFT(left, right)
        let freqRes = sampleRate / Float(fftLength)
        
        var lowEnergy: Float = 0      // 20-250 Hz
        var lowMidEnergy: Float = 0   // 250-500 Hz
        var midEnergy: Float = 0      // 500-2k Hz
        var upperMidEnergy: Float = 0 // 2k-5k Hz  
        var highEnergy: Float = 0     // 5k-10k Hz
        var airEnergy: Float = 0      // 10k+ Hz
        var totalEnergy: Float = 0
        
        for (index, magnitude) in spectrum.enumerated() {
            let frequency = Float(index) * freqRes
            let energy = magnitude * magnitude
            
            totalEnergy += energy
            
            switch frequency {
            case 20.0...250.0:
                lowEnergy += energy
            case 250.0...500.0:
                lowMidEnergy += energy
            case 500.0...2000.0:
                midEnergy += energy
            case 2000.0...5000.0:
                upperMidEnergy += energy
            case 5000.0...10000.0:
                highEnergy += energy
            case 10000.0...:
                airEnergy += energy
            default:
                break
            }
        }
        
        return SpectralBalance(
            lowEnergy: 10 * log10(lowEnergy + 1e-10),
            lowMidEnergy: 10 * log10(lowMidEnergy + 1e-10),
            midEnergy: 10 * log10(midEnergy + 1e-10),
            upperMidEnergy: 10 * log10(upperMidEnergy + 1e-10),
            highEnergy: 10 * log10(highEnergy + 1e-10),
            airEnergy: 10 * log10(airEnergy + 1e-10),
            totalEnergy: 10 * log10(totalEnergy + 1e-10)
        )
    }
    
    // MARK: - Dynamic Profile Analysis
    
    private func analyzeDynamicProfile(_ left: [Float], _ right: [Float]) -> DynamicProfile {
        let shortTermWindowSize = Int(3.0 * sampleRate) // 3 second windows
        let momentaryWindowSize = Int(0.4 * sampleRate) // 400ms windows
        
        var shortTermLoudness: [Float] = []
        var momentaryLoudness: [Float] = []
        
        // Short-term loudness (3s windows, 10% overlap)
        let shortTermStep = Int(0.1 * Float(shortTermWindowSize))
        var position = 0
        while position + shortTermWindowSize < left.count {
            let windowLeft = Array(left[position..<position + shortTermWindowSize])
            let windowRight = Array(right[position..<position + shortTermWindowSize])
            let loudness = calculateLUFS(windowLeft, windowRight, sampleRate: sampleRate)
            shortTermLoudness.append(loudness)
            position += shortTermStep
        }
        
        // Momentary loudness (400ms windows, 50% overlap)
        let momentaryStep = momentaryWindowSize / 2
        position = 0
        while position + momentaryWindowSize < left.count {
            let windowLeft = Array(left[position..<position + momentaryWindowSize])
            let windowRight = Array(right[position..<position + momentaryWindowSize])
            let loudness = calculateLUFS(windowLeft, windowRight, sampleRate: sampleRate)
            momentaryLoudness.append(loudness)
            position += momentaryStep
        }
        
        // Calculate loudness range (LRA)
        let sortedShortTerm = shortTermLoudness.filter { $0 > -70.0 }.sorted()
        let lra = sortedShortTerm.isEmpty ? 0.0 : 
            (sortedShortTerm[Int(0.95 * Float(sortedShortTerm.count))] - 
             sortedShortTerm[Int(0.10 * Float(sortedShortTerm.count))])
        
        // Peak-to-peak analysis
        let peakToPeak = (left + right).max()! - (left + right).min()!
        
        // Average dynamic level
        let averageDynamic = shortTermLoudness.reduce(0, +) / Float(shortTermLoudness.count)
        
        return DynamicProfile(
            shortTermLoudness: shortTermLoudness,
            momentaryLoudness: momentaryLoudness,
            loudnessRange: lra,
            gateThreshold: -70.0,
            peakToPeak: 20 * log10(peakToPeak),
            averageDynamic: averageDynamic
        )
    }
    
    // MARK: - Mix Balance Calculations
    
    private func calculateVocalPresence(_ vocalAnalysis: [VolumeAnalysis],
                                       _ beatAnalysis: [VolumeAnalysis]) -> Float {
        let vocalPresenceFreqs = vocalAnalysis.map { analysis in
            analysis.spectralBalance.presenceRatio
        }
        let beatPresenceFreqs = beatAnalysis.map { analysis in
            analysis.spectralBalance.presenceRatio  
        }
        
        let avgVocalPresence = vocalPresenceFreqs.reduce(0, +) / Float(vocalPresenceFreqs.count)
        let avgBeatPresence = beatPresenceFreqs.reduce(0, +) / Float(beatPresenceFreqs.count)
        
        return avgVocalPresence / (avgBeatPresence + 0.001) // Avoid division by zero
    }
    
    private func calculateInstrumentalMasking(_ vocalAnalysis: [VolumeAnalysis],
                                            _ beatAnalysis: [VolumeAnalysis]) -> Float {
        // Analyze spectral overlap in critical frequency bands
        let vocalMidEnergy = vocalAnalysis.map { $0.spectralBalance.midEnergy }.reduce(0, +) / Float(vocalAnalysis.count)
        let beatMidEnergy = beatAnalysis.map { $0.spectralBalance.midEnergy }.reduce(0, +) / Float(beatAnalysis.count)
        
        // Calculate masking coefficient (higher = more masking)
        let maskingCoeff = beatMidEnergy / (vocalMidEnergy + beatMidEnergy)
        return min(maskingCoeff, 1.0)
    }
    
    private func detectFrequencyConflicts(_ vocalAnalysis: [VolumeAnalysis],
                                        _ beatAnalysis: [VolumeAnalysis]) -> [FrequencyConflict] {
        var conflicts: [FrequencyConflict] = []
        
        // Check common conflict frequencies
        let conflictBands: [(Float, String)] = [
            (200.0, "Low-mid mud"),
            (400.0, "Boxiness"),  
            (800.0, "Nasal"),
            (1500.0, "Vocal body"),
            (3000.0, "Presence clash"),
            (5000.0, "Sibilance vs cymbals")
        ]
        
        for (index, vocalAnalysis) in vocalAnalysis.enumerated() {
            for (beatIndex, beatAnalysis) in beatAnalysis.enumerated() {
                for (frequency, description) in conflictBands {
                    let vocalEnergy = getEnergyAtFrequency(vocalAnalysis.spectralBalance, frequency)
                    let beatEnergy = getEnergyAtFrequency(beatAnalysis.spectralBalance, frequency)
                    
                    // Detect conflict if both have significant energy
                    if vocalEnergy > -20.0 && beatEnergy > -20.0 {
                        let severity = min(vocalEnergy, beatEnergy) / max(vocalEnergy, beatEnergy)
                        
                        if severity > 0.7 { // Significant conflict
                            let conflict = FrequencyConflict(
                                frequency: frequency,
                                severity: severity,
                                trackA: "Vocal \(index + 1)",
                                trackB: "Beat \(beatIndex + 1)",
                                suggestion: generateConflictSuggestion(frequency, description)
                            )
                            conflicts.append(conflict)
                        }
                    }
                }
            }
        }
        
        return conflicts
    }
    
    private func calculateOptimalLevels(vocalAnalysis: [VolumeAnalysis],
                                       beatAnalysis: [VolumeAnalysis],
                                       targetLUFS: Float) -> (vocal: Float, beat: Float) {
        
        let currentVocalLUFS = calculateCombinedLUFS(vocalAnalysis)
        let currentBeatLUFS = calculateCombinedLUFS(beatAnalysis)
        
        // Target vocal-to-beat ratio based on genre analysis
        let idealVocalToBeatRatio: Float = 3.0 // Vocals 3dB louder than beat
        
        // Calculate combined loudness
        let combinedLoudness = 10 * log10(
            pow(10, currentVocalLUFS / 10) + pow(10, currentBeatLUFS / 10)
        )
        
        // Calculate gains needed to reach target
        let totalGainNeeded = targetLUFS - combinedLoudness
        
        // Distribute gain to maintain ideal ratio
        let vocalGain = totalGainNeeded + (idealVocalToBeatRatio / 2)
        let beatGain = totalGainNeeded - (idealVocalToBeatRatio / 2)
        
        return (vocal: vocalGain, beat: beatGain)
    }
    
    private func analyzeSidechainNeeds(_ vocalAnalysis: [VolumeAnalysis],
                                      _ beatAnalysis: [VolumeAnalysis]) -> SidechainSuggestion? {
        
        let vocalLowMidEnergy = vocalAnalysis.map { $0.spectralBalance.lowMidEnergy }.reduce(0, +) / Float(vocalAnalysis.count)
        let beatLowMidEnergy = beatAnalysis.map { $0.spectralBalance.lowMidEnergy }.reduce(0, +) / Float(beatAnalysis.count)
        
        // Check if beat is masking vocals in low-mid range
        let maskingAmount = beatLowMidEnergy - vocalLowMidEnergy
        
        if maskingAmount > 6.0 { // Significant masking
            return SidechainSuggestion(
                shouldApply: true,
                threshold: -15.0,
                ratio: 4.0,
                amount: min(maskingAmount / 10.0, 0.5),
                reason: "Beat is masking vocals in 250-500Hz range"
            )
        } else if maskingAmount > 3.0 { // Moderate masking
            return SidechainSuggestion(
                shouldApply: true,
                threshold: -18.0,
                ratio: 2.5,
                amount: min(maskingAmount / 15.0, 0.3),
                reason: "Subtle sidechain recommended for clarity"
            )
        }
        
        return nil
    }
    
    // MARK: - Helper Functions
    
    private func calculateCombinedLUFS(_ analyses: [VolumeAnalysis]) -> Float {
        let linearSum = analyses.map { pow(10, $0.lufs / 10) }.reduce(0, +)
        return 10 * log10(linearSum + 1e-10)
    }
    
    private func calculatePerceivedLoudness(_ balance: SpectralBalance) -> Float {
        // Psychoacoustic weighting based on Fletcher-Munson curves
        let lowWeight: Float = 0.1
        let lowMidWeight: Float = 0.3
        let midWeight: Float = 1.0
        let upperMidWeight: Float = 1.2
        let highWeight: Float = 0.8
        let airWeight: Float = 0.4
        
        let weightedSum = 
            balance.lowEnergy * lowWeight +
            balance.lowMidEnergy * lowMidWeight +
            balance.midEnergy * midWeight +
            balance.upperMidEnergy * upperMidWeight +
            balance.highEnergy * highWeight +
            balance.airEnergy * airWeight
        
        return weightedSum / (lowWeight + lowMidWeight + midWeight + upperMidWeight + highWeight + airWeight)
    }
    
    private func getEnergyAtFrequency(_ balance: SpectralBalance, _ frequency: Float) -> Float {
        switch frequency {
        case 0...250: return balance.lowEnergy
        case 250...500: return balance.lowMidEnergy
        case 500...2000: return balance.midEnergy
        case 2000...5000: return balance.upperMidEnergy
        case 5000...10000: return balance.highEnergy
        default: return balance.airEnergy
        }
    }
    
    private func generateConflictSuggestion(_ frequency: Float, _ description: String) -> String {
        switch frequency {
        case 200.0:
            return "Cut 200Hz on beat tracks, high-pass vocals at 80-100Hz"
        case 400.0:
            return "Narrow cut at 400Hz on both tracks, favor vocals"
        case 800.0:
            return "Cut nasal frequencies on vocals, reduce 800Hz on beats"
        case 1500.0:
            return "EQ vocal body carefully, duck beats with sidechain"
        case 3000.0:
            return "Boost vocal presence, cut competing instruments"
        case 5000.0:
            return "De-ess vocals, high-cut cymbals above 8kHz"
        default:
            return "Balance energy between tracks in this frequency range"
        }
    }
    
    private func detectClipping(_ left: [Float], _ right: [Float]) -> [TimeInterval] {
        var clippingPoints: [TimeInterval] = []
        let threshold: Float = 0.99
        
        for (index, sample) in (left + right).enumerated() {
            if abs(sample) >= threshold {
                let timePoint = Double(index) / Double(sampleRate)
                clippingPoints.append(timePoint)
            }
        }
        
        return clippingPoints
    }
    
    private func performDetailedFFT(_ left: [Float], _ right: [Float]) -> [Float] {
        let mono = zip(left, right).map { ($0 + $1) / 2.0 }
        let paddedLength = fftLength
        var paddedSignal = [Float](repeating: 0, count: paddedLength)
        let copyLength = min(mono.count, paddedLength)
        paddedSignal[0..<copyLength] = mono[0..<copyLength]
        
        vDSP_vmul(paddedSignal, 1, window, 1, &paddedSignal, 1, vDSP_Length(paddedLength))
        
        var realIn = paddedSignal
        var imagIn = [Float](repeating: 0, count: paddedLength)
        var realOut = [Float](repeating: 0, count: paddedLength)
        var imagOut = [Float](repeating: 0, count: paddedLength)
        
        vDSP_DFT_Execute(fftSetup, &realIn, &imagIn, &realOut, &imagOut)
        
        var magnitudes = [Float](repeating: 0, count: paddedLength/2)
        realOut.withUnsafeMutableBufferPointer { realPtr in
            imagOut.withUnsafeMutableBufferPointer { imagPtr in
                var splitComplex = DSPSplitComplex(realp: realPtr.baseAddress!, imagp: imagPtr.baseAddress!)
                vDSP_zvmags(&splitComplex, 1, &magnitudes, 1, vDSP_Length(paddedLength/2))
            }
        }
        
        return magnitudes.map { sqrt($0) }
    }
    
    private func calculatePeakLevel(_ left: [Float], _ right: [Float]) -> Float {
        var leftPeak: Float = 0
        var rightPeak: Float = 0
        vDSP_maxmgv(left, 1, &leftPeak, vDSP_Length(left.count))
        vDSP_maxmgv(right, 1, &rightPeak, vDSP_Length(right.count))
        let peak = max(leftPeak, rightPeak)
        return peak > 0 ? 20 * log10(peak) : -80.0
    }
    
    private func calculateRMSLevel(_ left: [Float], _ right: [Float]) -> Float {
        var leftRMS: Float = 0
        var rightRMS: Float = 0
        vDSP_rmsqv(left, 1, &leftRMS, vDSP_Length(left.count))
        vDSP_rmsqv(right, 1, &rightRMS, vDSP_Length(right.count))
        let rms = (leftRMS + rightRMS) / 2.0
        return rms > 0 ? 20 * log10(rms) : -80.0
    }
    
    private func calculateIntegratedLUFS(_ left: [Float], _ right: [Float]) -> Float {
        return calculateLUFS(left, right, sampleRate: sampleRate)
    }
    
    private func calculateLUFS(_ left: [Float], _ right: [Float], sampleRate: Float) -> Float {
        let blockSize = Int(0.4 * sampleRate)
        let overlapSize = Int(0.1 * sampleRate)
        
        var blockLoudness: [Float] = []
        var position = 0
        
        while position + blockSize < left.count {
            let leftBlock = Array(left[position..<position+blockSize])
            let rightBlock = Array(right[position..<position+blockSize])
            
            let meanSquare = (leftBlock.map { $0 * $0 }.reduce(0, +) + 
                            rightBlock.map { $0 * $0 }.reduce(0, +)) / Float(blockSize * 2)
            
            if meanSquare > 0 {
                let loudness = -0.691 + 10 * log10(meanSquare)
                blockLoudness.append(loudness)
            }
            
            position += overlapSize
        }
        
        guard !blockLoudness.isEmpty else { return -70.0 }
        
        blockLoudness.sort(by: >)
        let gatedCount = Int(Float(blockLoudness.count) * 0.75)
        let gatedLoudness = Array(blockLoudness[0..<gatedCount])
        
        return gatedLoudness.reduce(0, +) / Float(gatedCount)
    }
    
    private static func createHannWindow(size: Int) -> [Float] {
        var window = [Float](repeating: 0, count: size)
        vDSP_hann_window(&window, vDSP_Length(size), Int32(vDSP_HANN_NORM))
        return window
    }
    
    private func createEmptyAnalysis() -> VolumeAnalysis {
        return VolumeAnalysis(
            peakLevel: -80.0,
            rmsLevel: -80.0,
            lufs: -70.0,
            crestFactor: 0.0,
            spectralBalance: SpectralBalance(
                lowEnergy: -80.0, lowMidEnergy: -80.0, midEnergy: -80.0,
                upperMidEnergy: -80.0, highEnergy: -80.0, airEnergy: -80.0,
                totalEnergy: -80.0
            ),
            perceivedLoudness: -80.0,
            headroom: 80.0,
            clippingPoints: [],
            dynamicProfile: DynamicProfile(
                shortTermLoudness: [], momentaryLoudness: [],
                loudnessRange: 0.0, gateThreshold: -70.0,
                peakToPeak: 0.0, averageDynamic: -80.0
            )
        )
    }
}