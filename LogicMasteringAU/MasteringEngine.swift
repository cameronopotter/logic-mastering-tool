import Foundation
import Accelerate

public class MasteringEngine {
    
    // Real-time DSP processing for Audio Unit
    public init() {}
    
    // Process a buffer of audio samples with a preset
    public func processBuffer(_ inputBuffer: UnsafeMutablePointer<Float>, 
                             outputBuffer: UnsafeMutablePointer<Float>,
                             frameCount: Int, 
                             preset: VocalPreset) {
        
        // Copy input to output first (in case we're processing in-place)
        if inputBuffer != outputBuffer {
            memcpy(outputBuffer, inputBuffer, frameCount * MemoryLayout<Float>.size)
        }
        
        // Apply preset-based processing
        applyPresetProcessing(outputBuffer, frameCount: frameCount, preset: preset)
    }
    
    private func applyPresetProcessing(_ buffer: UnsafeMutablePointer<Float>, 
                                     frameCount: Int, 
                                     preset: VocalPreset) {
        
        // Apply EQ
        applyEQ(buffer, frameCount: frameCount, settings: preset.eqSettings)
        
        // Apply compression
        applyCompression(buffer, frameCount: frameCount, settings: preset.compressionSettings)
        
        // Apply saturation if needed
        if preset.effectSettings.saturationAmount > 0 {
            applySaturation(buffer, frameCount: frameCount, amount: preset.effectSettings.saturationAmount)
        }
        
        // Apply soft limiting to prevent clipping
        applySoftLimiting(buffer, frameCount: frameCount)
    }
    
    // MARK: - DSP Functions
    
    private func applyEQ(_ buffer: UnsafeMutablePointer<Float>, 
                        frameCount: Int, 
                        settings: VocalPreset.EQSettings) {
        
        // Simplified EQ - in a real implementation, use proper biquad filters
        let highShelfGain = 1.0 + (settings.highShelfGain / 100.0)
        let midGain = 1.0 + (settings.midGain1 / 100.0)
        
        for i in 0..<frameCount {
            var sample = buffer[i]
            
            // Apply mid-range boost/cut
            sample *= Float(midGain)
            
            // Apply high shelf
            sample *= Float(highShelfGain)
            
            buffer[i] = sample
        }
    }
    
    private func applyCompression(_ buffer: UnsafeMutablePointer<Float>, 
                                 frameCount: Int, 
                                 settings: VocalPreset.CompressionSettings) {
        
        let threshold = settings.threshold / 100.0  // Convert to 0-1 range
        let ratio = settings.ratio
        let makeupGain = pow(10.0, settings.makeupGain / 20.0)
        
        for i in 0..<frameCount {
            let inputLevel = abs(buffer[i])
            
            if inputLevel > threshold {
                let excessLevel = inputLevel - threshold
                let compressedExcess = excessLevel / ratio
                let outputLevel = threshold + compressedExcess
                
                if inputLevel > 0 {
                    let compressionRatio = outputLevel / inputLevel
                    buffer[i] = buffer[i] * Float(compressionRatio * makeupGain)
                }
            } else {
                buffer[i] = buffer[i] * Float(makeupGain)
            }
        }
    }
    
    private func applySaturation(_ buffer: UnsafeMutablePointer<Float>, 
                               frameCount: Int, 
                               amount: Float) {
        
        let drive = 1.0 + (amount * 3.0)
        
        for i in 0..<frameCount {
            let driven = buffer[i] * drive
            
            // Soft saturation using tanh-like curve
            buffer[i] = driven / (1.0 + abs(driven))
        }
    }
    
    private func applySoftLimiting(_ buffer: UnsafeMutablePointer<Float>, frameCount: Int) {
        let threshold: Float = 0.95
        
        for i in 0..<frameCount {
            let sample = buffer[i]
            
            if abs(sample) > threshold {
                let sign: Float = sample > 0 ? 1.0 : -1.0
                buffer[i] = sign * (threshold + (abs(sample) - threshold) / (1.0 + abs(sample) - threshold))
            }
        }
    }
}