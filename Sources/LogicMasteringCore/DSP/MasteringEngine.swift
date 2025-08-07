import Foundation
import Accelerate
import AVFoundation

public class MasteringEngine {
    
    public struct ProcessingParameters {
        let sampleRate: Float
        let blockSize: Int
        let channels: Int
    }
    
    private var sampleRate: Float = 44100.0
    private var blockSize: Int = 512
    
    private let compressor = DynamicsProcessor()
    private let eq = ParametricEQ()
    private let limiter = BrickwallLimiter()
    private let spatialProcessor = StereoProcessor()
    
    public init() {}
    
    public func configure(parameters: ProcessingParameters) {
        self.sampleRate = parameters.sampleRate
        self.blockSize = parameters.blockSize
        
        compressor.configure(sampleRate: sampleRate)
        eq.configure(sampleRate: sampleRate)
        limiter.configure(sampleRate: sampleRate)
        spatialProcessor.configure(sampleRate: sampleRate)
    }
    
    public func processBuffer(_ inputBuffer: AVAudioPCMBuffer, 
                            with preset: VocalPreset) -> AVAudioPCMBuffer? {
        guard let outputBuffer = AVAudioPCMBuffer(
            pcmFormat: inputBuffer.format,
            frameCapacity: inputBuffer.frameCapacity
        ) else { return nil }
        
        outputBuffer.frameLength = inputBuffer.frameLength
        
        guard let inputData = inputBuffer.floatChannelData,
              let outputData = outputBuffer.floatChannelData else { return nil }
        
        let frameCount = Int(inputBuffer.frameLength)
        let channelCount = Int(inputBuffer.format.channelCount)
        
        for channel in 0..<channelCount {
            let input = inputData[channel]
            let output = outputData[channel]
            
            // Copy input to output initially
            memcpy(output, input, frameCount * MemoryLayout<Float>.size)
            
            // Apply processing chain
            eq.process(output, frameCount: frameCount, settings: preset.eqSettings)
            compressor.process(output, frameCount: frameCount, settings: preset.compressionSettings)
            limiter.process(output, frameCount: frameCount)
        }
        
        // Apply stereo processing
        if channelCount == 2 {
            spatialProcessor.process(
                left: outputData[0],
                right: outputData[1],
                frameCount: frameCount,
                width: preset.mixSettings.stereoWidth
            )
        }
        
        return outputBuffer
    }
}

// MARK: - Parametric EQ
class ParametricEQ {
    private var sampleRate: Float = 44100.0
    
    private var highpassFilter = BiquadFilter()
    private var lowShelfFilter = BiquadFilter()
    private var midFilter1 = BiquadFilter()
    private var midFilter2 = BiquadFilter()
    private var highShelfFilter = BiquadFilter()
    
    func configure(sampleRate: Float) {
        self.sampleRate = sampleRate
    }
    
    func process(_ buffer: UnsafeMutablePointer<Float>, 
                frameCount: Int, 
                settings: VocalPreset.EQSettings) {
        
        // High-pass filter
        highpassFilter.setHighPass(frequency: settings.highPassFreq, 
                                  sampleRate: sampleRate, q: 0.707)
        highpassFilter.process(buffer, frameCount: frameCount)
        
        // Low shelf
        lowShelfFilter.setLowShelf(frequency: settings.lowShelfFreq,
                                  gain: settings.lowShelfGain,
                                  sampleRate: sampleRate)
        lowShelfFilter.process(buffer, frameCount: frameCount)
        
        // Mid frequency 1
        midFilter1.setPeaking(frequency: settings.midFreq1,
                             gain: settings.midGain1,
                             q: settings.midQ1,
                             sampleRate: sampleRate)
        midFilter1.process(buffer, frameCount: frameCount)
        
        // Mid frequency 2
        midFilter2.setPeaking(frequency: settings.midFreq2,
                             gain: settings.midGain2,
                             q: settings.midQ2,
                             sampleRate: sampleRate)
        midFilter2.process(buffer, frameCount: frameCount)
        
        // High shelf
        highShelfFilter.setHighShelf(frequency: settings.highShelfFreq,
                                    gain: settings.highShelfGain,
                                    sampleRate: sampleRate)
        highShelfFilter.process(buffer, frameCount: frameCount)
    }
}

// MARK: - Dynamics Processor
class DynamicsProcessor {
    private var sampleRate: Float = 44100.0
    private var envelope: Float = 0.0
    private var gain: Float = 1.0
    
    func configure(sampleRate: Float) {
        self.sampleRate = sampleRate
    }
    
    func process(_ buffer: UnsafeMutablePointer<Float>,
                frameCount: Int,
                settings: VocalPreset.CompressionSettings) {
        
        let threshold = settings.threshold
        let ratio = settings.ratio
        let attackTime = settings.attack / 1000.0 // Convert to seconds
        let releaseTime = settings.release / 1000.0
        let makeupGain = settings.makeupGain
        
        let attackCoeff = exp(-1.0 / (attackTime * sampleRate))
        let releaseCoeff = exp(-1.0 / (releaseTime * sampleRate))
        
        for i in 0..<frameCount {
            let inputLevel = abs(buffer[i])
            let inputLevelDb = inputLevel > 0 ? 20.0 * log10(inputLevel) : -80.0
            
            // Envelope follower
            if inputLevelDb > envelope {
                envelope = inputLevelDb + (envelope - inputLevelDb) * attackCoeff
            } else {
                envelope = inputLevelDb + (envelope - inputLevelDb) * releaseCoeff
            }
            
            // Compression calculation
            if envelope > threshold {
                let overThreshold = envelope - threshold
                let compressedLevel = threshold + overThreshold / ratio
                let gainReduction = envelope - compressedLevel
                gain = pow(10.0, -gainReduction / 20.0)
            } else {
                gain = 1.0
            }
            
            // Apply gain and makeup gain
            buffer[i] = buffer[i] * gain * pow(10.0, makeupGain / 20.0)
        }
    }
}

// MARK: - Biquad Filter
class BiquadFilter {
    private var b0: Float = 1.0, b1: Float = 0.0, b2: Float = 0.0
    private var a1: Float = 0.0, a2: Float = 0.0
    private var x1: Float = 0.0, x2: Float = 0.0
    private var y1: Float = 0.0, y2: Float = 0.0
    
    func setHighPass(frequency: Float, sampleRate: Float, q: Float) {
        let w = 2.0 * Float.pi * frequency / sampleRate
        let cosw = cos(w)
        let sinw = sin(w)
        let alpha = sinw / (2.0 * q)
        
        let norm = 1.0 / (1.0 + alpha)
        
        b0 = (1.0 + cosw) / 2.0 * norm
        b1 = -(1.0 + cosw) * norm
        b2 = (1.0 + cosw) / 2.0 * norm
        a1 = -2.0 * cosw * norm
        a2 = (1.0 - alpha) * norm
    }
    
    func setLowShelf(frequency: Float, gain: Float, sampleRate: Float) {
        let w = 2.0 * Float.pi * frequency / sampleRate
        let cosw = cos(w)
        let sinw = sin(w)
        let A = pow(10.0, gain / 40.0)
        let beta = sqrt(A) / 1.0
        
        let norm = 1.0 / ((A + 1.0) + (A - 1.0) * cosw + beta * sinw)
        
        b0 = A * ((A + 1.0) - (A - 1.0) * cosw + beta * sinw) * norm
        b1 = 2.0 * A * ((A - 1.0) - (A + 1.0) * cosw) * norm
        b2 = A * ((A + 1.0) - (A - 1.0) * cosw - beta * sinw) * norm
        a1 = -2.0 * ((A - 1.0) + (A + 1.0) * cosw) * norm
        a2 = ((A + 1.0) + (A - 1.0) * cosw - beta * sinw) * norm
    }
    
    func setHighShelf(frequency: Float, gain: Float, sampleRate: Float) {
        let w = 2.0 * Float.pi * frequency / sampleRate
        let cosw = cos(w)
        let sinw = sin(w)
        let A = pow(10.0, gain / 40.0)
        let beta = sqrt(A) / 1.0
        
        let norm = 1.0 / ((A + 1.0) - (A - 1.0) * cosw + beta * sinw)
        
        b0 = A * ((A + 1.0) + (A - 1.0) * cosw + beta * sinw) * norm
        b1 = -2.0 * A * ((A - 1.0) + (A + 1.0) * cosw) * norm
        b2 = A * ((A + 1.0) + (A - 1.0) * cosw - beta * sinw) * norm
        a1 = 2.0 * ((A - 1.0) - (A + 1.0) * cosw) * norm
        a2 = ((A + 1.0) - (A - 1.0) * cosw - beta * sinw) * norm
    }
    
    func setPeaking(frequency: Float, gain: Float, q: Float, sampleRate: Float) {
        let w = 2.0 * Float.pi * frequency / sampleRate
        let cosw = cos(w)
        let sinw = sin(w)
        let A = pow(10.0, gain / 40.0)
        let alpha = sinw / (2.0 * q)
        
        let norm = 1.0 / (1.0 + alpha / A)
        
        b0 = (1.0 + alpha * A) * norm
        b1 = -2.0 * cosw * norm
        b2 = (1.0 - alpha * A) * norm
        a1 = -2.0 * cosw * norm
        a2 = (1.0 - alpha / A) * norm
    }
    
    func process(_ buffer: UnsafeMutablePointer<Float>, frameCount: Int) {
        for i in 0..<frameCount {
            let input = buffer[i]
            let output = b0 * input + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2
            
            // Shift delay line
            x2 = x1
            x1 = input
            y2 = y1
            y1 = output
            
            buffer[i] = output
        }
    }
}

// MARK: - Brickwall Limiter
class BrickwallLimiter {
    private var sampleRate: Float = 44100.0
    private var lookAheadSamples: Int = 256
    private var delayBuffer: [Float] = []
    private var delayIndex: Int = 0
    private var envelope: Float = 0.0
    
    func configure(sampleRate: Float) {
        self.sampleRate = sampleRate
        self.lookAheadSamples = Int(sampleRate * 0.005) // 5ms lookahead
        self.delayBuffer = Array(repeating: 0.0, count: lookAheadSamples)
    }
    
    func process(_ buffer: UnsafeMutablePointer<Float>, frameCount: Int) {
        let threshold: Float = -0.1 // -0.1 dB threshold
        let releaseTime: Float = 0.01 // 10ms release
        let releaseCoeff = exp(-1.0 / (releaseTime * sampleRate))
        
        for i in 0..<frameCount {
            let input = buffer[i]
            
            // Store in delay buffer
            delayBuffer[delayIndex] = input
            
            // Calculate envelope from current sample
            let level = abs(input)
            let levelDb = level > 0 ? 20.0 * log10(level) : -80.0
            
            if levelDb > envelope {
                envelope = levelDb
            } else {
                envelope = levelDb + (envelope - levelDb) * releaseCoeff
            }
            
            // Calculate gain reduction
            var gainReduction: Float = 0.0
            if envelope > threshold {
                gainReduction = envelope - threshold
            }
            
            let gain = pow(10.0, -gainReduction / 20.0)
            
            // Apply gain to delayed sample
            let delayedSample = delayBuffer[(delayIndex + 1) % lookAheadSamples]
            buffer[i] = delayedSample * gain
            
            delayIndex = (delayIndex + 1) % lookAheadSamples
        }
    }
}

// MARK: - Stereo Processor
class StereoProcessor {
    private var sampleRate: Float = 44100.0
    
    func configure(sampleRate: Float) {
        self.sampleRate = sampleRate
    }
    
    func process(left: UnsafeMutablePointer<Float>,
                right: UnsafeMutablePointer<Float>,
                frameCount: Int,
                width: Float) {
        
        // Mid-Side processing for width control
        for i in 0..<frameCount {
            let leftSample = left[i]
            let rightSample = right[i]
            
            // Convert to Mid-Side
            let mid = (leftSample + rightSample) * 0.5
            let side = (leftSample - rightSample) * 0.5
            
            // Apply width control
            let processedSide = side * width * 2.0
            
            // Convert back to Left-Right
            left[i] = mid + processedSide
            right[i] = mid - processedSide
        }
    }
}