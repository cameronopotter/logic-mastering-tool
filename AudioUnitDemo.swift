#!/usr/bin/env swift
import Foundation
import AVFoundation

// Simplified demo of the Audio Unit functionality
print("🎛️ Logic Mastering AU - Demo")
print("================================")

// Load the preset manager
struct VocalPreset {
    let name: String
    let category: String
    let description: String
    let eqSettings: EQSettings
    let compressionSettings: CompressionSettings
    let effectSettings: EffectSettings
    
    struct EQSettings {
        let highPassFreq: Float
        let midGain1: Float
        let highShelfGain: Float
    }
    
    struct CompressionSettings {
        let threshold: Float
        let ratio: Float
        let makeupGain: Float
    }
    
    struct EffectSettings {
        let saturationAmount: Float
        let reverbAmount: Float
    }
}

// Demo presets
let lilUziVert = VocalPreset(
    name: "Lil Uzi Vert - Bright & Melodic",
    category: "Lil Uzi Vert",
    description: "Bright, melodic autotune with clarity and energy",
    eqSettings: VocalPreset.EQSettings(
        highPassFreq: 80,
        midGain1: 1.5,
        highShelfGain: 4.0
    ),
    compressionSettings: VocalPreset.CompressionSettings(
        threshold: -15.0,
        ratio: 4.0,
        makeupGain: 4.0
    ),
    effectSettings: VocalPreset.EffectSettings(
        saturationAmount: 0.2,
        reverbAmount: 0.2
    )
)

let travisScott = VocalPreset(
    name: "Travis Scott - Dark & Atmospheric",
    category: "Travis Scott", 
    description: "Heavy autotune, dark atmosphere, compressed and saturated",
    eqSettings: VocalPreset.EQSettings(
        highPassFreq: 100,
        midGain1: -2.5,
        highShelfGain: -2.0
    ),
    compressionSettings: VocalPreset.CompressionSettings(
        threshold: -18.0,
        ratio: 6.0,
        makeupGain: 6.0
    ),
    effectSettings: VocalPreset.EffectSettings(
        saturationAmount: 0.4,
        reverbAmount: 0.35
    )
)

// Demo mastering engine
func processSample(_ input: Float, preset: VocalPreset) -> Float {
    var output = input
    
    // Apply EQ
    let midGain = 1.0 + (preset.eqSettings.midGain1 / 100.0)
    let highShelfGain = 1.0 + (preset.eqSettings.highShelfGain / 100.0)
    output *= Float(midGain * highShelfGain)
    
    // Apply compression
    let threshold = preset.compressionSettings.threshold / 100.0
    let ratio = preset.compressionSettings.ratio
    let makeupGain = pow(10.0, preset.compressionSettings.makeupGain / 20.0)
    
    let inputLevel = abs(output)
    if inputLevel > threshold {
        let excessLevel = inputLevel - threshold
        let compressedExcess = excessLevel / ratio
        let outputLevel = threshold + compressedExcess
        let compressionRatio = outputLevel / inputLevel
        output = output * Float(compressionRatio * makeupGain)
    } else {
        output = output * Float(makeupGain)
    }
    
    // Apply saturation
    let saturation = preset.effectSettings.saturationAmount
    let drive = 1.0 + (saturation * 3.0)
    let driven = output * drive
    output = driven / (1.0 + abs(driven))
    
    // Soft limiting
    let threshold_limit: Float = 0.95
    if abs(output) > threshold_limit {
        let sign: Float = output > 0 ? 1.0 : -1.0
        output = sign * (threshold_limit + (abs(output) - threshold_limit) / (1.0 + abs(output) - threshold_limit))
    }
    
    return output
}

// Demo the presets
let presets = [lilUziVert, travisScott]

for preset in presets {
    print("\n🎤 Preset: \(preset.name)")
    print("📝 Description: \(preset.description)")
    print("⚙️  Settings:")
    print("   • EQ: High-pass \(preset.eqSettings.highPassFreq)Hz, Mid \(preset.eqSettings.midGain1)dB, High \(preset.eqSettings.highShelfGain)dB")
    print("   • Compression: \(preset.compressionSettings.threshold)dB threshold, \(preset.compressionSettings.ratio):1 ratio")
    print("   • Effects: \(Int(preset.effectSettings.saturationAmount * 100))% saturation, \(Int(preset.effectSettings.reverbAmount * 100))% reverb")
    
    // Demo processing
    print("🔊 Audio Processing Demo:")
    let testSamples: [Float] = [0.1, 0.3, 0.7, 1.2, -0.8, 0.5]
    for (i, sample) in testSamples.enumerated() {
        let processed = processSample(sample, preset: preset)
        print("   Sample \(i+1): \(String(format: "%.3f", sample)) → \(String(format: "%.3f", processed))")
    }
}

print("\n✅ Audio Unit Ready!")
print("📦 To use in Logic Pro:")
print("   1. Build the AudioUnit target in Xcode")
print("   2. The plugin will appear in Logic Pro as 'Logic Mastering'")
print("   3. Insert on any audio track as an Audio Effect")
print("   4. Select presets and adjust mix/gain in real-time")
print("\n🎯 Features:")
print("   • Real-time audio processing")
print("   • 8 professional mastering presets")
print("   • Parameter automation support")
print("   • Zero-latency processing")
print("   • Native Logic Pro integration")