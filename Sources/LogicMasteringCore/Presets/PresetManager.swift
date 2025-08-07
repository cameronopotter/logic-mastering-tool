import Foundation

public struct VocalPreset: Codable {
    public let id: UUID
    public let name: String
    public let category: PresetCategory
    public let description: String
    
    public let eqSettings: EQSettings
    public let compressionSettings: CompressionSettings
    public let effectSettings: EffectSettings
    public let mixSettings: MixSettings
    
    public enum PresetCategory: String, Codable, CaseIterable {
        case travisScott = "Travis Scott"
        case lilUziVert = "Lil Uzi Vert"
        case drake = "Drake"
        case future = "Future"
        case custom = "Custom"
        case clean = "Clean"
        case warm = "Warm"
        case bright = "Bright"
        case aggressive = "Aggressive"
    }
    
    public struct EQSettings: Codable {
        public let highPassFreq: Float
        public let lowShelfGain: Float
        public let lowShelfFreq: Float
        public let midFreq1: Float
        public let midGain1: Float
        public let midQ1: Float
        public let midFreq2: Float
        public let midGain2: Float
        public let midQ2: Float
        public let highShelfGain: Float
        public let highShelfFreq: Float
        public let airBoostFreq: Float
        public let airBoostGain: Float
    }
    
    public struct CompressionSettings: Codable {
        public let threshold: Float
        public let ratio: Float
        public let attack: Float
        public let release: Float
        public let knee: Float
        public let makeupGain: Float
        public let mix: Float
    }
    
    public struct EffectSettings: Codable {
        public let reverbAmount: Float
        public let reverbType: String
        public let reverbPreDelay: Float
        public let reverbDecay: Float
        public let delayAmount: Float
        public let delayTime: String
        public let delayFeedback: Float
        public let saturationAmount: Float
        public let autotuneSpeed: Float
        public let autotuneKey: String?
        public let formantShift: Float
    }
    
    public struct MixSettings: Codable {
        public let vocalLevel: Float
        public let beatLevel: Float
        public let sidechain: Bool
        public let sidechainAmount: Float
        public let stereoWidth: Float
        public let pan: Float
    }
}

public class PresetManager {
    
    private var presets: [VocalPreset] = []
    private let presetsDirectory: URL
    
    public init() {
        let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        self.presetsDirectory = documentsPath.appendingPathComponent("LogicMasteringTool/Presets")
        
        try? FileManager.default.createDirectory(at: presetsDirectory, withIntermediateDirectories: true)
        
        loadFactoryPresets()
        loadUserPresets()
    }
    
    private func loadFactoryPresets() {
        presets.append(createTravisScottPreset())
        presets.append(createLilUziVertPreset())
        presets.append(createDrakePreset())
        presets.append(createFuturePreset())
        presets.append(createCleanVocalPreset())
        presets.append(createWarmVocalPreset())
        presets.append(createBrightVocalPreset())
        presets.append(createAggressivePreset())
    }
    
    private func createTravisScottPreset() -> VocalPreset {
        return VocalPreset(
            id: UUID(),
            name: "Travis Scott - Dark & Atmospheric",
            category: .travisScott,
            description: "Heavy autotune, dark atmosphere, compressed and saturated",
            eqSettings: VocalPreset.EQSettings(
                highPassFreq: 100,
                lowShelfGain: 3.0,
                lowShelfFreq: 200,
                midFreq1: 600,
                midGain1: -2.5,
                midQ1: 0.8,
                midFreq2: 2500,
                midGain2: -1.5,
                midQ2: 0.6,
                highShelfGain: -2.0,
                highShelfFreq: 8000,
                airBoostFreq: 12000,
                airBoostGain: 1.0
            ),
            compressionSettings: VocalPreset.CompressionSettings(
                threshold: -18.0,
                ratio: 6.0,
                attack: 0.5,
                release: 50.0,
                knee: 0.5,
                makeupGain: 6.0,
                mix: 0.85
            ),
            effectSettings: VocalPreset.EffectSettings(
                reverbAmount: 0.35,
                reverbType: "Large Hall",
                reverbPreDelay: 20.0,
                reverbDecay: 2.5,
                delayAmount: 0.25,
                delayTime: "1/8 dotted",
                delayFeedback: 0.35,
                saturationAmount: 0.4,
                autotuneSpeed: 0.0,
                autotuneKey: "C Minor",
                formantShift: -2.0
            ),
            mixSettings: VocalPreset.MixSettings(
                vocalLevel: -3.0,
                beatLevel: -6.0,
                sidechain: true,
                sidechainAmount: 0.3,
                stereoWidth: 0.6,
                pan: 0.0
            )
        )
    }
    
    private func createLilUziVertPreset() -> VocalPreset {
        return VocalPreset(
            id: UUID(),
            name: "Lil Uzi Vert - Bright & Melodic",
            category: .lilUziVert,
            description: "Bright, melodic autotune with clarity and energy",
            eqSettings: VocalPreset.EQSettings(
                highPassFreq: 80,
                lowShelfGain: -1.0,
                lowShelfFreq: 150,
                midFreq1: 800,
                midGain1: 1.5,
                midQ1: 0.7,
                midFreq2: 3500,
                midGain2: 3.0,
                midQ2: 0.8,
                highShelfGain: 4.0,
                highShelfFreq: 10000,
                airBoostFreq: 15000,
                airBoostGain: 3.0
            ),
            compressionSettings: VocalPreset.CompressionSettings(
                threshold: -15.0,
                ratio: 4.0,
                attack: 1.0,
                release: 60.0,
                knee: 1.0,
                makeupGain: 4.0,
                mix: 0.7
            ),
            effectSettings: VocalPreset.EffectSettings(
                reverbAmount: 0.2,
                reverbType: "Medium Hall",
                reverbPreDelay: 10.0,
                reverbDecay: 1.5,
                delayAmount: 0.15,
                delayTime: "1/16",
                delayFeedback: 0.2,
                saturationAmount: 0.2,
                autotuneSpeed: 30.0,
                autotuneKey: nil,
                formantShift: 0.0
            ),
            mixSettings: VocalPreset.MixSettings(
                vocalLevel: -2.0,
                beatLevel: -5.0,
                sidechain: false,
                sidechainAmount: 0.0,
                stereoWidth: 0.8,
                pan: 0.0
            )
        )
    }
    
    private func createDrakePreset() -> VocalPreset {
        return VocalPreset(
            id: UUID(),
            name: "Drake - Warm & Natural",
            category: .drake,
            description: "Warm, natural vocals with subtle processing",
            eqSettings: VocalPreset.EQSettings(
                highPassFreq: 60,
                lowShelfGain: 2.0,
                lowShelfFreq: 250,
                midFreq1: 500,
                midGain1: 1.0,
                midQ1: 0.5,
                midFreq2: 2000,
                midGain2: 1.5,
                midQ2: 0.6,
                highShelfGain: 2.0,
                highShelfFreq: 12000,
                airBoostFreq: 16000,
                airBoostGain: 1.5
            ),
            compressionSettings: VocalPreset.CompressionSettings(
                threshold: -12.0,
                ratio: 3.0,
                attack: 5.0,
                release: 80.0,
                knee: 1.5,
                makeupGain: 3.0,
                mix: 0.6
            ),
            effectSettings: VocalPreset.EffectSettings(
                reverbAmount: 0.15,
                reverbType: "Studio Room",
                reverbPreDelay: 5.0,
                reverbDecay: 0.8,
                delayAmount: 0.1,
                delayTime: "1/8",
                delayFeedback: 0.1,
                saturationAmount: 0.15,
                autotuneSpeed: 65.0,
                autotuneKey: nil,
                formantShift: 0.0
            ),
            mixSettings: VocalPreset.MixSettings(
                vocalLevel: -2.5,
                beatLevel: -5.5,
                sidechain: false,
                sidechainAmount: 0.0,
                stereoWidth: 0.3,
                pan: 0.0
            )
        )
    }
    
    private func createFuturePreset() -> VocalPreset {
        return VocalPreset(
            id: UUID(),
            name: "Future - Mumble & Atmospheric",
            category: .future,
            description: "Heavy effects, mumble-style processing",
            eqSettings: VocalPreset.EQSettings(
                highPassFreq: 120,
                lowShelfGain: 4.0,
                lowShelfFreq: 300,
                midFreq1: 700,
                midGain1: -3.0,
                midQ1: 0.9,
                midFreq2: 3000,
                midGain2: 2.0,
                midQ2: 0.7,
                highShelfGain: -1.0,
                highShelfFreq: 7000,
                airBoostFreq: 11000,
                airBoostGain: 0.5
            ),
            compressionSettings: VocalPreset.CompressionSettings(
                threshold: -20.0,
                ratio: 8.0,
                attack: 0.1,
                release: 30.0,
                knee: 0.3,
                makeupGain: 8.0,
                mix: 0.9
            ),
            effectSettings: VocalPreset.EffectSettings(
                reverbAmount: 0.45,
                reverbType: "Cathedral",
                reverbPreDelay: 30.0,
                reverbDecay: 3.0,
                delayAmount: 0.35,
                delayTime: "1/4 triplet",
                delayFeedback: 0.45,
                saturationAmount: 0.5,
                autotuneSpeed: 10.0,
                autotuneKey: nil,
                formantShift: -3.0
            ),
            mixSettings: VocalPreset.MixSettings(
                vocalLevel: -4.0,
                beatLevel: -7.0,
                sidechain: true,
                sidechainAmount: 0.4,
                stereoWidth: 0.7,
                pan: 0.0
            )
        )
    }
    
    private func createCleanVocalPreset() -> VocalPreset {
        return VocalPreset(
            id: UUID(),
            name: "Clean & Clear",
            category: .clean,
            description: "Transparent processing for clear vocals",
            eqSettings: VocalPreset.EQSettings(
                highPassFreq: 75,
                lowShelfGain: 0.0,
                lowShelfFreq: 200,
                midFreq1: 1000,
                midGain1: 0.0,
                midQ1: 0.7,
                midFreq2: 4000,
                midGain2: 1.0,
                midQ2: 0.7,
                highShelfGain: 1.5,
                highShelfFreq: 10000,
                airBoostFreq: 14000,
                airBoostGain: 2.0
            ),
            compressionSettings: VocalPreset.CompressionSettings(
                threshold: -10.0,
                ratio: 2.5,
                attack: 10.0,
                release: 100.0,
                knee: 2.0,
                makeupGain: 2.0,
                mix: 0.5
            ),
            effectSettings: VocalPreset.EffectSettings(
                reverbAmount: 0.1,
                reverbType: "Small Room",
                reverbPreDelay: 0.0,
                reverbDecay: 0.5,
                delayAmount: 0.0,
                delayTime: "1/8",
                delayFeedback: 0.0,
                saturationAmount: 0.05,
                autotuneSpeed: 100.0,
                autotuneKey: nil,
                formantShift: 0.0
            ),
            mixSettings: VocalPreset.MixSettings(
                vocalLevel: -1.0,
                beatLevel: -4.0,
                sidechain: false,
                sidechainAmount: 0.0,
                stereoWidth: 0.1,
                pan: 0.0
            )
        )
    }
    
    private func createWarmVocalPreset() -> VocalPreset {
        return VocalPreset(
            id: UUID(),
            name: "Warm & Vintage",
            category: .warm,
            description: "Analog warmth with vintage character",
            eqSettings: VocalPreset.EQSettings(
                highPassFreq: 50,
                lowShelfGain: 3.0,
                lowShelfFreq: 300,
                midFreq1: 600,
                midGain1: 1.5,
                midQ1: 0.5,
                midFreq2: 2500,
                midGain2: -0.5,
                midQ2: 0.6,
                highShelfGain: -1.0,
                highShelfFreq: 8000,
                airBoostFreq: 12000,
                airBoostGain: 0.5
            ),
            compressionSettings: VocalPreset.CompressionSettings(
                threshold: -14.0,
                ratio: 3.5,
                attack: 8.0,
                release: 120.0,
                knee: 2.0,
                makeupGain: 3.5,
                mix: 0.65
            ),
            effectSettings: VocalPreset.EffectSettings(
                reverbAmount: 0.2,
                reverbType: "Vintage Plate",
                reverbPreDelay: 15.0,
                reverbDecay: 1.2,
                delayAmount: 0.15,
                delayTime: "1/8 triplet",
                delayFeedback: 0.25,
                saturationAmount: 0.35,
                autotuneSpeed: 80.0,
                autotuneKey: nil,
                formantShift: -1.0
            ),
            mixSettings: VocalPreset.MixSettings(
                vocalLevel: -2.0,
                beatLevel: -5.0,
                sidechain: false,
                sidechainAmount: 0.0,
                stereoWidth: 0.4,
                pan: 0.0
            )
        )
    }
    
    private func createBrightVocalPreset() -> VocalPreset {
        return VocalPreset(
            id: UUID(),
            name: "Bright & Modern",
            category: .bright,
            description: "Crystal clear with modern presence",
            eqSettings: VocalPreset.EQSettings(
                highPassFreq: 90,
                lowShelfGain: -2.0,
                lowShelfFreq: 200,
                midFreq1: 1200,
                midGain1: 2.0,
                midQ1: 0.7,
                midFreq2: 5000,
                midGain2: 4.0,
                midQ2: 0.8,
                highShelfGain: 5.0,
                highShelfFreq: 12000,
                airBoostFreq: 18000,
                airBoostGain: 4.0
            ),
            compressionSettings: VocalPreset.CompressionSettings(
                threshold: -12.0,
                ratio: 4.5,
                attack: 2.0,
                release: 50.0,
                knee: 0.8,
                makeupGain: 4.5,
                mix: 0.75
            ),
            effectSettings: VocalPreset.EffectSettings(
                reverbAmount: 0.12,
                reverbType: "Bright Hall",
                reverbPreDelay: 8.0,
                reverbDecay: 1.0,
                delayAmount: 0.08,
                delayTime: "1/16",
                delayFeedback: 0.15,
                saturationAmount: 0.1,
                autotuneSpeed: 50.0,
                autotuneKey: nil,
                formantShift: 1.0
            ),
            mixSettings: VocalPreset.MixSettings(
                vocalLevel: -1.5,
                beatLevel: -4.5,
                sidechain: false,
                sidechainAmount: 0.0,
                stereoWidth: 0.5,
                pan: 0.0
            )
        )
    }
    
    private func createAggressivePreset() -> VocalPreset {
        return VocalPreset(
            id: UUID(),
            name: "Aggressive & Punchy",
            category: .aggressive,
            description: "Hard-hitting vocals with aggressive processing",
            eqSettings: VocalPreset.EQSettings(
                highPassFreq: 110,
                lowShelfGain: 1.0,
                lowShelfFreq: 250,
                midFreq1: 900,
                midGain1: 3.0,
                midQ1: 1.0,
                midFreq2: 3500,
                midGain2: 5.0,
                midQ2: 0.9,
                highShelfGain: 3.0,
                highShelfFreq: 9000,
                airBoostFreq: 13000,
                airBoostGain: 2.0
            ),
            compressionSettings: VocalPreset.CompressionSettings(
                threshold: -24.0,
                ratio: 10.0,
                attack: 0.1,
                release: 20.0,
                knee: 0.2,
                makeupGain: 10.0,
                mix: 0.95
            ),
            effectSettings: VocalPreset.EffectSettings(
                reverbAmount: 0.05,
                reverbType: "Tight Room",
                reverbPreDelay: 0.0,
                reverbDecay: 0.3,
                delayAmount: 0.02,
                delayTime: "1/32",
                delayFeedback: 0.05,
                saturationAmount: 0.6,
                autotuneSpeed: 20.0,
                autotuneKey: nil,
                formantShift: 2.0
            ),
            mixSettings: VocalPreset.MixSettings(
                vocalLevel: 0.0,
                beatLevel: -3.0,
                sidechain: true,
                sidechainAmount: 0.5,
                stereoWidth: 0.2,
                pan: 0.0
            )
        )
    }
    
    public func getAllPresets() -> [VocalPreset] {
        return presets
    }
    
    public func getPreset(byId id: UUID) -> VocalPreset? {
        return presets.first { $0.id == id }
    }
    
    public func getPresets(byCategory category: VocalPreset.PresetCategory) -> [VocalPreset] {
        return presets.filter { $0.category == category }
    }
    
    public func saveUserPreset(_ preset: VocalPreset) {
        presets.append(preset)
        
        let encoder = JSONEncoder()
        encoder.outputFormatting = .prettyPrinted
        
        if let data = try? encoder.encode(preset) {
            let filename = "\(preset.name.replacingOccurrences(of: " ", with: "_")).json"
            let fileURL = presetsDirectory.appendingPathComponent(filename)
            try? data.write(to: fileURL)
        }
    }
    
    private func loadUserPresets() {
        guard let files = try? FileManager.default.contentsOfDirectory(at: presetsDirectory, 
                                                                      includingPropertiesForKeys: nil) else { return }
        
        let decoder = JSONDecoder()
        
        for file in files where file.pathExtension == "json" {
            if let data = try? Data(contentsOf: file),
               let preset = try? decoder.decode(VocalPreset.self, from: data) {
                presets.append(preset)
            }
        }
    }
    
    public func interpolatePresets(_ preset1: VocalPreset, _ preset2: VocalPreset, mix: Float) -> VocalPreset {
        let mixInv = 1.0 - mix
        
        let interpolatedEQ = VocalPreset.EQSettings(
            highPassFreq: preset1.eqSettings.highPassFreq * mixInv + preset2.eqSettings.highPassFreq * mix,
            lowShelfGain: preset1.eqSettings.lowShelfGain * mixInv + preset2.eqSettings.lowShelfGain * mix,
            lowShelfFreq: preset1.eqSettings.lowShelfFreq * mixInv + preset2.eqSettings.lowShelfFreq * mix,
            midFreq1: preset1.eqSettings.midFreq1 * mixInv + preset2.eqSettings.midFreq1 * mix,
            midGain1: preset1.eqSettings.midGain1 * mixInv + preset2.eqSettings.midGain1 * mix,
            midQ1: preset1.eqSettings.midQ1 * mixInv + preset2.eqSettings.midQ1 * mix,
            midFreq2: preset1.eqSettings.midFreq2 * mixInv + preset2.eqSettings.midFreq2 * mix,
            midGain2: preset1.eqSettings.midGain2 * mixInv + preset2.eqSettings.midGain2 * mix,
            midQ2: preset1.eqSettings.midQ2 * mixInv + preset2.eqSettings.midQ2 * mix,
            highShelfGain: preset1.eqSettings.highShelfGain * mixInv + preset2.eqSettings.highShelfGain * mix,
            highShelfFreq: preset1.eqSettings.highShelfFreq * mixInv + preset2.eqSettings.highShelfFreq * mix,
            airBoostFreq: preset1.eqSettings.airBoostFreq * mixInv + preset2.eqSettings.airBoostFreq * mix,
            airBoostGain: preset1.eqSettings.airBoostGain * mixInv + preset2.eqSettings.airBoostGain * mix
        )
        
        let interpolatedCompression = VocalPreset.CompressionSettings(
            threshold: preset1.compressionSettings.threshold * mixInv + preset2.compressionSettings.threshold * mix,
            ratio: preset1.compressionSettings.ratio * mixInv + preset2.compressionSettings.ratio * mix,
            attack: preset1.compressionSettings.attack * mixInv + preset2.compressionSettings.attack * mix,
            release: preset1.compressionSettings.release * mixInv + preset2.compressionSettings.release * mix,
            knee: preset1.compressionSettings.knee * mixInv + preset2.compressionSettings.knee * mix,
            makeupGain: preset1.compressionSettings.makeupGain * mixInv + preset2.compressionSettings.makeupGain * mix,
            mix: preset1.compressionSettings.mix * mixInv + preset2.compressionSettings.mix * mix
        )
        
        let interpolatedEffects = VocalPreset.EffectSettings(
            reverbAmount: preset1.effectSettings.reverbAmount * mixInv + preset2.effectSettings.reverbAmount * mix,
            reverbType: mix < 0.5 ? preset1.effectSettings.reverbType : preset2.effectSettings.reverbType,
            reverbPreDelay: preset1.effectSettings.reverbPreDelay * mixInv + preset2.effectSettings.reverbPreDelay * mix,
            reverbDecay: preset1.effectSettings.reverbDecay * mixInv + preset2.effectSettings.reverbDecay * mix,
            delayAmount: preset1.effectSettings.delayAmount * mixInv + preset2.effectSettings.delayAmount * mix,
            delayTime: mix < 0.5 ? preset1.effectSettings.delayTime : preset2.effectSettings.delayTime,
            delayFeedback: preset1.effectSettings.delayFeedback * mixInv + preset2.effectSettings.delayFeedback * mix,
            saturationAmount: preset1.effectSettings.saturationAmount * mixInv + preset2.effectSettings.saturationAmount * mix,
            autotuneSpeed: preset1.effectSettings.autotuneSpeed * mixInv + preset2.effectSettings.autotuneSpeed * mix,
            autotuneKey: mix < 0.5 ? preset1.effectSettings.autotuneKey : preset2.effectSettings.autotuneKey,
            formantShift: preset1.effectSettings.formantShift * mixInv + preset2.effectSettings.formantShift * mix
        )
        
        let interpolatedMix = VocalPreset.MixSettings(
            vocalLevel: preset1.mixSettings.vocalLevel * mixInv + preset2.mixSettings.vocalLevel * mix,
            beatLevel: preset1.mixSettings.beatLevel * mixInv + preset2.mixSettings.beatLevel * mix,
            sidechain: mix < 0.5 ? preset1.mixSettings.sidechain : preset2.mixSettings.sidechain,
            sidechainAmount: preset1.mixSettings.sidechainAmount * mixInv + preset2.mixSettings.sidechainAmount * mix,
            stereoWidth: preset1.mixSettings.stereoWidth * mixInv + preset2.mixSettings.stereoWidth * mix,
            pan: preset1.mixSettings.pan * mixInv + preset2.mixSettings.pan * mix
        )
        
        return VocalPreset(
            id: UUID(),
            name: "Interpolated (\(preset1.name) + \(preset2.name))",
            category: .custom,
            description: "Custom interpolated preset",
            eqSettings: interpolatedEQ,
            compressionSettings: interpolatedCompression,
            effectSettings: interpolatedEffects,
            mixSettings: interpolatedMix
        )
    }
}