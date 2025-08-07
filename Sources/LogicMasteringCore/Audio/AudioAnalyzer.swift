import Foundation
import Accelerate
import AVFoundation
import CoreML

public class AudioAnalyzer {
    
    public struct AnalysisResult {
        let peakLevel: Float
        let rmsLevel: Float
        let lufs: Float
        let frequencySpectrum: [Float]
        let dominantFrequencies: [Float]
        let spectralCentroid: Float
        let isVocal: Bool
        let dynamicRange: Float
        let stereoWidth: Float
    }
    
    private let fftSetup: vDSP_DFT_Setup
    private let fftLength = 2048
    private var window: [Float]
    
    public init() {
        guard let setup = vDSP_DFT_zrop_CreateSetup(nil, vDSP_Length(fftLength), .FORWARD) else {
            fatalError("Failed to create FFT setup")
        }
        self.fftSetup = setup
        self.window = AudioAnalyzer.createHannWindow(size: fftLength)
    }
    
    deinit {
        vDSP_DFT_DestroySetup(fftSetup)
    }
    
    public func analyzeBuffer(_ buffer: AVAudioPCMBuffer) -> AnalysisResult {
        guard let channelData = buffer.floatChannelData else {
            return AnalysisResult(
                peakLevel: 0, rmsLevel: 0, lufs: -70,
                frequencySpectrum: [], dominantFrequencies: [],
                spectralCentroid: 0, isVocal: false,
                dynamicRange: 0, stereoWidth: 0
            )
        }
        
        let frameLength = Int(buffer.frameLength)
        let channelCount = Int(buffer.format.channelCount)
        
        let leftChannel = Array(UnsafeBufferPointer(start: channelData[0], count: frameLength))
        let rightChannel = channelCount > 1 ? 
            Array(UnsafeBufferPointer(start: channelData[1], count: frameLength)) : leftChannel
        
        let peakLevel = calculatePeakLevel(leftChannel, rightChannel)
        let rmsLevel = calculateRMSLevel(leftChannel, rightChannel)
        let lufs = calculateLUFS(leftChannel, rightChannel, sampleRate: Float(buffer.format.sampleRate))
        let spectrum = performFFT(leftChannel)
        let dominantFreqs = findDominantFrequencies(spectrum, sampleRate: Float(buffer.format.sampleRate))
        let centroid = calculateSpectralCentroid(spectrum, sampleRate: Float(buffer.format.sampleRate))
        let isVocal = detectVocalPresence(spectrum, centroid: centroid)
        let dynamicRange = calculateDynamicRange(leftChannel, rightChannel)
        let stereoWidth = calculateStereoWidth(leftChannel, rightChannel)
        
        return AnalysisResult(
            peakLevel: peakLevel,
            rmsLevel: rmsLevel,
            lufs: lufs,
            frequencySpectrum: spectrum,
            dominantFrequencies: dominantFreqs,
            spectralCentroid: centroid,
            isVocal: isVocal,
            dynamicRange: dynamicRange,
            stereoWidth: stereoWidth
        )
    }
    
    private func calculatePeakLevel(_ left: [Float], _ right: [Float]) -> Float {
        var leftPeak: Float = 0
        var rightPeak: Float = 0
        
        vDSP_maxmgv(left, 1, &leftPeak, vDSP_Length(left.count))
        vDSP_maxmgv(right, 1, &rightPeak, vDSP_Length(right.count))
        
        return max(leftPeak, rightPeak)
    }
    
    private func calculateRMSLevel(_ left: [Float], _ right: [Float]) -> Float {
        var leftRMS: Float = 0
        var rightRMS: Float = 0
        
        vDSP_rmsqv(left, 1, &leftRMS, vDSP_Length(left.count))
        vDSP_rmsqv(right, 1, &rightRMS, vDSP_Length(right.count))
        
        return (leftRMS + rightRMS) / 2.0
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
    
    private func performFFT(_ signal: [Float]) -> [Float] {
        let paddedLength = fftLength
        var paddedSignal = [Float](repeating: 0, count: paddedLength)
        let copyLength = min(signal.count, paddedLength)
        paddedSignal[0..<copyLength] = signal[0..<copyLength]
        
        vDSP_vmul(paddedSignal, 1, window, 1, &paddedSignal, 1, vDSP_Length(paddedLength))
        
        var realIn = [Float](repeating: 0, count: paddedLength)
        var imagIn = [Float](repeating: 0, count: paddedLength)
        var realOut = [Float](repeating: 0, count: paddedLength)
        var imagOut = [Float](repeating: 0, count: paddedLength)
        
        realIn = paddedSignal
        
        vDSP_DFT_Execute(fftSetup, &realIn, &imagIn, &realOut, &imagOut)
        
        var magnitudes = [Float](repeating: 0, count: paddedLength/2)
        var splitComplex = DSPSplitComplex(realp: &realOut, imagp: &imagOut)
        vDSP_zvmags(&splitComplex, 1, &magnitudes, 1, vDSP_Length(paddedLength/2))
        
        var normalizedMagnitudes = magnitudes
        var max: Float = 0
        vDSP_maxv(magnitudes, 1, &max, vDSP_Length(magnitudes.count))
        if max > 0 {
            var divisor = max
            vDSP_vsdiv(magnitudes, 1, &divisor, &normalizedMagnitudes, 1, vDSP_Length(magnitudes.count))
        }
        
        return normalizedMagnitudes
    }
    
    private func findDominantFrequencies(_ spectrum: [Float], sampleRate: Float) -> [Float] {
        var peaks: [(index: Int, magnitude: Float)] = []
        
        for i in 1..<spectrum.count-1 {
            if spectrum[i] > spectrum[i-1] && spectrum[i] > spectrum[i+1] && spectrum[i] > 0.1 {
                let frequency = Float(i) * sampleRate / Float(fftLength)
                peaks.append((index: i, magnitude: spectrum[i]))
            }
        }
        
        peaks.sort { $0.magnitude > $1.magnitude }
        let topPeaks = Array(peaks.prefix(5))
        
        return topPeaks.map { Float($0.index) * sampleRate / Float(fftLength) }
    }
    
    private func calculateSpectralCentroid(_ spectrum: [Float], sampleRate: Float) -> Float {
        var weightedSum: Float = 0
        var magnitudeSum: Float = 0
        
        for (index, magnitude) in spectrum.enumerated() {
            let frequency = Float(index) * sampleRate / Float(fftLength)
            weightedSum += frequency * magnitude
            magnitudeSum += magnitude
        }
        
        return magnitudeSum > 0 ? weightedSum / magnitudeSum : 0
    }
    
    private func detectVocalPresence(_ spectrum: [Float], centroid: Float) -> Bool {
        let vocalRange = 85.0...255.0
        let vocalFormantRange = 700.0...3000.0
        
        let hasVocalFundamental = vocalRange.contains(Double(centroid))
        
        let formantEnergy = spectrum[14...50].reduce(0, +)
        let totalEnergy = spectrum.reduce(0, +)
        let formantRatio = totalEnergy > 0 ? formantEnergy / totalEnergy : 0
        
        return hasVocalFundamental || formantRatio > 0.3
    }
    
    private func calculateDynamicRange(_ left: [Float], _ right: [Float]) -> Float {
        var peakLevel: Float = 0
        var rmsLevel: Float = 0
        
        vDSP_maxmgv(left, 1, &peakLevel, vDSP_Length(left.count))
        vDSP_rmsqv(left, 1, &rmsLevel, vDSP_Length(left.count))
        
        guard rmsLevel > 0 else { return 0 }
        return 20 * log10(peakLevel / rmsLevel)
    }
    
    private func calculateStereoWidth(_ left: [Float], _ right: [Float]) -> Float {
        guard left.count == right.count else { return 0 }
        
        var correlation: Float = 0
        vDSP_dotpr(left, 1, right, 1, &correlation, vDSP_Length(left.count))
        
        var leftPower: Float = 0
        var rightPower: Float = 0
        vDSP_svesq(left, 1, &leftPower, vDSP_Length(left.count))
        vDSP_svesq(right, 1, &rightPower, vDSP_Length(right.count))
        
        let denominator = sqrt(leftPower * rightPower)
        guard denominator > 0 else { return 0 }
        
        let normalizedCorrelation = correlation / denominator
        return 1.0 - abs(normalizedCorrelation)
    }
    
    private static func createHannWindow(size: Int) -> [Float] {
        var window = [Float](repeating: 0, count: size)
        vDSP_hann_window(&window, vDSP_Length(size), Int32(vDSP_HANN_NORM))
        return window
    }
}