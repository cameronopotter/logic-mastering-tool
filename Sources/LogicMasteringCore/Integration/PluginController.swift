import Foundation
import AudioUnit
import CoreAudio
import AVFoundation

public class PluginController {
    
    public enum PluginType {
        case eq
        case compressor
        case reverb
        case delay
        case autotune
        case saturation
        case limiter
        case deesser
        case gate
        case custom(String)
    }
    
    public struct PluginInstance {
        let audioUnit: AudioUnit
        let componentDescription: AudioComponentDescription
        let parameters: [AUParameterAddress: Float]
        var bypass: Bool
    }
    
    private let logicController = LogicProController()
    private var audioEngine = AVAudioEngine()
    private var installedPlugins: [String: AudioComponent] = [:]
    
    public init() {
        scanAvailablePlugins()
    }
    
    public func scanAvailablePlugins() {
        installedPlugins.removeAll()
        
        // Logic Pro built-in plugins
        let logicPlugins = [
            "Channel EQ": AudioComponentDescription(
                componentType: kAudioUnitType_Effect,
                componentSubType: 0x6368656e, // 'chen'
                componentManufacturer: 0x6170706c, // 'appl'
                componentFlags: 0,
                componentFlagsMask: 0
            ),
            "Compressor": AudioComponentDescription(
                componentType: kAudioUnitType_Effect,
                componentSubType: 0x636d7072, // 'cmpr'
                componentManufacturer: 0x6170706c,
                componentFlags: 0,
                componentFlagsMask: 0
            ),
            "ChromaVerb": AudioComponentDescription(
                componentType: kAudioUnitType_Effect,
                componentSubType: 0x6368726d, // 'chrm'
                componentManufacturer: 0x6170706c,
                componentFlags: 0,
                componentFlagsMask: 0
            ),
            "Echo": AudioComponentDescription(
                componentType: kAudioUnitType_Effect,
                componentSubType: 0x6563686f, // 'echo'
                componentManufacturer: 0x6170706c,
                componentFlags: 0,
                componentFlagsMask: 0
            ),
            "Pitch Correction": AudioComponentDescription(
                componentType: kAudioUnitType_Effect,
                componentSubType: 0x70697463, // 'pitc'
                componentManufacturer: 0x6170706c,
                componentFlags: 0,
                componentFlagsMask: 0
            ),
            "DeEsser": AudioComponentDescription(
                componentType: kAudioUnitType_Effect,
                componentSubType: 0x64656573, // 'dees'
                componentManufacturer: 0x6170706c,
                componentFlags: 0,
                componentFlagsMask: 0
            ),
            "Multipressor": AudioComponentDescription(
                componentType: kAudioUnitType_Effect,
                componentSubType: 0x6d637072, // 'mcpr'
                componentManufacturer: 0x6170706c,
                componentFlags: 0,
                componentFlagsMask: 0
            ),
            "Tape Delay": AudioComponentDescription(
                componentType: kAudioUnitType_Effect,
                componentSubType: 0x74617065, // 'tape'
                componentManufacturer: 0x6170706c,
                componentFlags: 0,
                componentFlagsMask: 0
            )
        ]
        
        for (name, var description) in logicPlugins {
            if let component = AudioComponentFindNext(nil, &description) {
                installedPlugins[name] = component
            }
        }
    }
    
    public func getAvailablePlugins() -> [String] {
        return Array(installedPlugins.keys)
    }
    
    public func createPluginInstance(name: String) -> PluginInstance? {
        guard let component = installedPlugins[name] else {
            print("Plugin not found: \(name)")
            return nil
        }
        
        var audioUnit: AudioUnit?
        let result = AudioComponentInstanceNew(component, &audioUnit)
        
        guard result == noErr, let unit = audioUnit else {
            print("Failed to create AudioUnit instance for \(name)")
            return nil
        }
        
        let componentDesc = AudioComponentDescription(
            componentType: kAudioUnitType_Effect,
            componentSubType: 0,
            componentManufacturer: 0x6170706c,
            componentFlags: 0,
            componentFlagsMask: 0
        )
        
        return PluginInstance(
            audioUnit: unit,
            componentDescription: componentDesc,
            parameters: [:],
            bypass: false
        )
    }
    
    public func setPluginParameter(_ plugin: PluginInstance, 
                                  parameter: AUParameterAddress, 
                                  value: Float) {
        let result = AudioUnitSetParameter(
            plugin.audioUnit,
            AudioUnitParameterID(parameter),
            kAudioUnitScope_Global,
            0,
            value,
            0
        )
        
        if result != noErr {
            print("Failed to set parameter \(parameter) to \(value)")
        }
    }
    
    public func getPluginParameter(_ plugin: PluginInstance, 
                                  parameter: AUParameterAddress) -> Float {
        var value: Float = 0
        let result = AudioUnitGetParameter(
            plugin.audioUnit,
            AudioUnitParameterID(parameter),
            kAudioUnitScope_Global,
            0,
            &value
        )
        
        if result != noErr {
            print("Failed to get parameter \(parameter)")
            return 0
        }
        
        return value
    }
    
    public func bypassPlugin(_ plugin: PluginInstance, bypass: Bool) {
        var bypassParam: UInt32 = bypass ? 1 : 0
        let result = AudioUnitSetProperty(
            plugin.audioUnit,
            kAudioUnitProperty_BypassEffect,
            kAudioUnitScope_Global,
            0,
            &bypassParam,
            UInt32(MemoryLayout<UInt32>.size)
        )
        
        if result != noErr {
            print("Failed to set bypass state")
        }
    }
    
    // MARK: - Logic-specific Plugin Parameter Mappings
    
    public func applyChannelEQSettings(_ trackIndex: Int, 
                                      settings: VocalPreset.EQSettings) {
        let parameters = ChannelEQParameters()
        
        // High-pass filter
        logicController.setPluginParameter(
            trackIndex: trackIndex,
            pluginIndex: 0,
            parameter: parameters.highpassFreq,
            value: settings.highPassFreq
        )
        logicController.setPluginParameter(
            trackIndex: trackIndex,
            pluginIndex: 0,
            parameter: parameters.highpassEnabled,
            value: 1.0
        )
        
        // Low shelf
        logicController.setPluginParameter(
            trackIndex: trackIndex,
            pluginIndex: 0,
            parameter: parameters.lowShelfFreq,
            value: settings.lowShelfFreq
        )
        logicController.setPluginParameter(
            trackIndex: trackIndex,
            pluginIndex: 0,
            parameter: parameters.lowShelfGain,
            value: settings.lowShelfGain
        )
        logicController.setPluginParameter(
            trackIndex: trackIndex,
            pluginIndex: 0,
            parameter: parameters.lowShelfEnabled,
            value: abs(settings.lowShelfGain) > 0.1 ? 1.0 : 0.0
        )
        
        // Mid frequency 1
        logicController.setPluginParameter(
            trackIndex: trackIndex,
            pluginIndex: 0,
            parameter: parameters.mid1Freq,
            value: settings.midFreq1
        )
        logicController.setPluginParameter(
            trackIndex: trackIndex,
            pluginIndex: 0,
            parameter: parameters.mid1Gain,
            value: settings.midGain1
        )
        logicController.setPluginParameter(
            trackIndex: trackIndex,
            pluginIndex: 0,
            parameter: parameters.mid1Q,
            value: settings.midQ1
        )
        logicController.setPluginParameter(
            trackIndex: trackIndex,
            pluginIndex: 0,
            parameter: parameters.mid1Enabled,
            value: abs(settings.midGain1) > 0.1 ? 1.0 : 0.0
        )
        
        // Mid frequency 2
        logicController.setPluginParameter(
            trackIndex: trackIndex,
            pluginIndex: 0,
            parameter: parameters.mid2Freq,
            value: settings.midFreq2
        )
        logicController.setPluginParameter(
            trackIndex: trackIndex,
            pluginIndex: 0,
            parameter: parameters.mid2Gain,
            value: settings.midGain2
        )
        logicController.setPluginParameter(
            trackIndex: trackIndex,
            pluginIndex: 0,
            parameter: parameters.mid2Q,
            value: settings.midQ2
        )
        logicController.setPluginParameter(
            trackIndex: trackIndex,
            pluginIndex: 0,
            parameter: parameters.mid2Enabled,
            value: abs(settings.midGain2) > 0.1 ? 1.0 : 0.0
        )
        
        // High shelf
        logicController.setPluginParameter(
            trackIndex: trackIndex,
            pluginIndex: 0,
            parameter: parameters.highShelfFreq,
            value: settings.highShelfFreq
        )
        logicController.setPluginParameter(
            trackIndex: trackIndex,
            pluginIndex: 0,
            parameter: parameters.highShelfGain,
            value: settings.highShelfGain
        )
        logicController.setPluginParameter(
            trackIndex: trackIndex,
            pluginIndex: 0,
            parameter: parameters.highShelfEnabled,
            value: abs(settings.highShelfGain) > 0.1 ? 1.0 : 0.0
        )
    }
    
    public func applyCompressorSettings(_ trackIndex: Int,
                                       settings: VocalPreset.CompressionSettings) {
        let parameters = CompressorParameters()
        
        logicController.setPluginParameter(
            trackIndex: trackIndex,
            pluginIndex: 1,
            parameter: parameters.threshold,
            value: settings.threshold
        )
        
        logicController.setPluginParameter(
            trackIndex: trackIndex,
            pluginIndex: 1,
            parameter: parameters.ratio,
            value: settings.ratio
        )
        
        logicController.setPluginParameter(
            trackIndex: trackIndex,
            pluginIndex: 1,
            parameter: parameters.attack,
            value: settings.attack
        )
        
        logicController.setPluginParameter(
            trackIndex: trackIndex,
            pluginIndex: 1,
            parameter: parameters.release,
            value: settings.release
        )
        
        logicController.setPluginParameter(
            trackIndex: trackIndex,
            pluginIndex: 1,
            parameter: parameters.knee,
            value: settings.knee
        )
        
        logicController.setPluginParameter(
            trackIndex: trackIndex,
            pluginIndex: 1,
            parameter: parameters.makeupGain,
            value: settings.makeupGain
        )
        
        logicController.setPluginParameter(
            trackIndex: trackIndex,
            pluginIndex: 1,
            parameter: parameters.mix,
            value: settings.mix * 100.0
        )
    }
    
    public func applyReverbSettings(_ trackIndex: Int,
                                   settings: VocalPreset.EffectSettings) {
        guard settings.reverbAmount > 0 else { return }
        
        let parameters = ChromaVerbParameters()
        
        logicController.setPluginParameter(
            trackIndex: trackIndex,
            pluginIndex: 2,
            parameter: parameters.mix,
            value: settings.reverbAmount * 100.0
        )
        
        logicController.setPluginParameter(
            trackIndex: trackIndex,
            pluginIndex: 2,
            parameter: parameters.preDelay,
            value: settings.reverbPreDelay
        )
        
        logicController.setPluginParameter(
            trackIndex: trackIndex,
            pluginIndex: 2,
            parameter: parameters.decay,
            value: settings.reverbDecay
        )
        
        // Map reverb type to parameter value
        let reverbTypeValue: Float = {
            switch settings.reverbType {
            case "Small Room": return 0.1
            case "Medium Hall": return 0.3
            case "Large Hall": return 0.5
            case "Cathedral": return 0.7
            case "Bright Hall": return 0.9
            default: return 0.3
            }
        }()
        
        logicController.setPluginParameter(
            trackIndex: trackIndex,
            pluginIndex: 2,
            parameter: parameters.roomType,
            value: reverbTypeValue
        )
    }
    
    public func applyDelaySettings(_ trackIndex: Int,
                                  settings: VocalPreset.EffectSettings) {
        guard settings.delayAmount > 0 else { return }
        
        let parameters = EchoParameters()
        
        logicController.setPluginParameter(
            trackIndex: trackIndex,
            pluginIndex: 3,
            parameter: parameters.mix,
            value: settings.delayAmount * 100.0
        )
        
        logicController.setPluginParameter(
            trackIndex: trackIndex,
            pluginIndex: 3,
            parameter: parameters.feedback,
            value: settings.delayFeedback * 100.0
        )
        
        // Map delay time to parameter value
        let delayTimeValue: Float = {
            switch settings.delayTime {
            case "1/32": return 0.03125
            case "1/16": return 0.0625
            case "1/8 triplet": return 0.083333
            case "1/8": return 0.125
            case "1/8 dotted": return 0.1875
            case "1/4 triplet": return 0.1666667
            case "1/4": return 0.25
            default: return 0.125
            }
        }()
        
        logicController.setPluginParameter(
            trackIndex: trackIndex,
            pluginIndex: 3,
            parameter: parameters.time,
            value: delayTimeValue
        )
    }
}

// MARK: - Parameter Mappings

struct ChannelEQParameters {
    let highpassFreq = "highpass_frequency"
    let highpassEnabled = "highpass_enabled"
    let lowShelfFreq = "low_shelf_frequency"
    let lowShelfGain = "low_shelf_gain"
    let lowShelfEnabled = "low_shelf_enabled"
    let mid1Freq = "mid1_frequency"
    let mid1Gain = "mid1_gain"
    let mid1Q = "mid1_q"
    let mid1Enabled = "mid1_enabled"
    let mid2Freq = "mid2_frequency"
    let mid2Gain = "mid2_gain"
    let mid2Q = "mid2_q"
    let mid2Enabled = "mid2_enabled"
    let highShelfFreq = "high_shelf_frequency"
    let highShelfGain = "high_shelf_gain"
    let highShelfEnabled = "high_shelf_enabled"
}

struct CompressorParameters {
    let threshold = "threshold"
    let ratio = "ratio"
    let attack = "attack"
    let release = "release"
    let knee = "knee"
    let makeupGain = "makeup_gain"
    let mix = "mix"
    let autoGain = "auto_gain"
}

struct ChromaVerbParameters {
    let mix = "mix"
    let preDelay = "predelay"
    let decay = "decay"
    let roomType = "room_type"
    let damping = "damping"
    let earlyReflections = "early_reflections"
}

struct EchoParameters {
    let mix = "mix"
    let feedback = "feedback"
    let time = "time"
    let highCut = "high_cut"
    let lowCut = "low_cut"
}