import AudioToolbox
import AVFoundation
import CoreAudio
import os

public class LogicMasteringAU: AUAudioUnit {
    private var inputBus: AUAudioUnitBus
    private var outputBus: AUAudioUnitBus
    private var _inputBusses: AUAudioUnitBusArray!
    private var _outputBusses: AUAudioUnitBusArray!
    
    // DSP Engine
    private let masteringEngine = MasteringEngine()
    private var currentPreset: VocalPreset?
    
    // Audio processing properties
    private var maxFramesToRender: UInt32 = 512
    private var sampleRate: Double = 44100.0
    
    // Parameters
    private var _parameterTree: AUParameterTree!
    private var mixParameter: AUParameter!
    private var gainParameter: AUParameter!
    private var presetParameter: AUParameter!
    
    private let logger = Logger(subsystem: "com.logicmastering.au", category: "LogicMasteringAU")
    
    public override init(componentDescription: AudioComponentDescription,
                        options: AudioComponentInstantiationOptions = []) throws {
        
        // Create audio format (stereo, 44.1kHz, 32-bit float)
        let format = AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 2)!
        
        // Create input and output busses
        inputBus = try AUAudioUnitBus(format: format)
        outputBus = try AUAudioUnitBus(format: format)
        
        try super.init(componentDescription: componentDescription, options: options)
        
        // Initialize bus arrays
        _inputBusses = AUAudioUnitBusArray(audioUnit: self, busType: .input, busses: [inputBus])
        _outputBusses = AUAudioUnitBusArray(audioUnit: self, busType: .output, busses: [outputBus])
        
        setupParameters()
        setupFactoryPresets()
        
        logger.info("LogicMasteringAU initialized successfully")
    }
    
    // MARK: - Audio Unit Properties
    
    public override var inputBusses: AUAudioUnitBusArray {
        return _inputBusses
    }
    
    public override var outputBusses: AUAudioUnitBusArray {
        return _outputBusses
    }
    
    public override var parameterTree: AUParameterTree? {
        return _parameterTree
    }
    
    public override var maximumFramesToRender: AUAudioFrameCount {
        get { return maxFramesToRender }
        set { maxFramesToRender = newValue }
    }
    
    public override var canProcessInPlace: Bool { return true }
    
    // MARK: - Parameter Setup
    
    private func setupParameters() {
        // Mix parameter (dry/wet)
        mixParameter = AUParameterTree.createParameter(
            withIdentifier: "mix",
            name: "Mix",
            address: 1,
            min: 0.0,
            max: 100.0,
            unit: .percent,
            unitName: nil,
            flags: [.flag_IsReadable, .flag_IsWritable],
            valueStrings: nil,
            dependentParameters: nil
        )
        mixParameter.value = 100.0
        
        // Gain parameter
        gainParameter = AUParameterTree.createParameter(
            withIdentifier: "gain",
            name: "Output Gain",
            address: 2,
            min: -20.0,
            max: 20.0,
            unit: .decibels,
            unitName: nil,
            flags: [.flag_IsReadable, .flag_IsWritable],
            valueStrings: nil,
            dependentParameters: nil
        )
        gainParameter.value = 0.0
        
        // Preset parameter
        presetParameter = AUParameterTree.createParameter(
            withIdentifier: "preset",
            name: "Mastering Preset",
            address: 3,
            min: 0,
            max: 7,
            unit: .indexed,
            unitName: nil,
            flags: [.flag_IsReadable, .flag_IsWritable],
            valueStrings: ["Travis Scott", "Lil Uzi Vert", "Drake", "Future", "Clean", "Warm", "Aggressive", "Custom"],
            dependentParameters: nil
        )
        presetParameter.value = 1 // Default to Lil Uzi Vert
        
        // Create parameter tree
        _parameterTree = AUParameterTree.createTree(withChildren: [mixParameter, gainParameter, presetParameter])
        
        // Set parameter callbacks
        _parameterTree.implementorValueObserver = { [weak self] parameter, value in
            self?.parameterChanged(parameter: parameter, value: value)
        }
        
        _parameterTree.implementorValueProvider = { [weak self] parameter in
            return self?.getParameterValue(parameter: parameter) ?? 0.0
        }
    }
    
    private func setupFactoryPresets() {
        let presetManager = PresetManager()
        let travisScott = presetManager.getPresets(byCategory: .travisScott).first!
        let lilUziVert = presetManager.getPresets(byCategory: .lilUziVert).first!
        let drake = presetManager.getPresets(byCategory: .drake).first!
        let future = presetManager.getPresets(byCategory: .future).first!
        let clean = presetManager.getPresets(byCategory: .clean).first!
        let warm = presetManager.getPresets(byCategory: .warm).first!
        
        factoryPresets = [
            AUAudioUnitPreset(number: 0, name: "Travis Scott - Dark & Atmospheric"),
            AUAudioUnitPreset(number: 1, name: "Lil Uzi Vert - Bright & Melodic"),
            AUAudioUnitPreset(number: 2, name: "Drake - Warm & Natural"),
            AUAudioUnitPreset(number: 3, name: "Future - Mumble & Atmospheric"),
            AUAudioUnitPreset(number: 4, name: "Clean & Clear"),
            AUAudioUnitPreset(number: 5, name: "Warm & Vintage"),
            AUAudioUnitPreset(number: 6, name: "Aggressive"),
            AUAudioUnitPreset(number: 7, name: "Custom")
        ]
        
        // Set default preset
        currentPreset = lilUziVert
        logger.info("Factory presets configured")
    }
    
    // MARK: - Parameter Callbacks
    
    private func parameterChanged(parameter: AUParameter, value: AUValue) {
        switch parameter.address {
        case 1: // Mix
            logger.debug("Mix parameter changed to: \\(value)%")
        case 2: // Gain
            logger.debug("Gain parameter changed to: \\(value) dB")
        case 3: // Preset
            selectPreset(index: Int(value))
        default:
            break
        }
    }
    
    private func getParameterValue(parameter: AUParameter) -> AUValue {
        switch parameter.address {
        case 1: return mixParameter.value
        case 2: return gainParameter.value
        case 3: return presetParameter.value
        default: return 0.0
        }
    }
    
    private func selectPreset(index: Int) {
        let presetManager = PresetManager()
        
        switch index {
        case 0:
            currentPreset = presetManager.getPresets(byCategory: .travisScott).first
        case 1:
            currentPreset = presetManager.getPresets(byCategory: .lilUziVert).first
        case 2:
            currentPreset = presetManager.getPresets(byCategory: .drake).first
        case 3:
            currentPreset = presetManager.getPresets(byCategory: .future).first
        case 4:
            currentPreset = presetManager.getPresets(byCategory: .clean).first
        case 5:
            currentPreset = presetManager.getPresets(byCategory: .warm).first
        case 6:
            currentPreset = presetManager.getPresets(byCategory: .aggressive).first
        default:
            currentPreset = presetManager.getPresets(byCategory: .lilUziVert).first
        }
        
        if let preset = currentPreset {
            logger.info("Selected preset: \\(preset.name)")
        }
    }
    
    // MARK: - Audio Processing
    
    public override var internalRenderBlock: AUInternalRenderBlock {
        return { [weak self] (actionFlags, timestamp, frameCount, outputBusNumber, outputData, realtimeEventListHead, pullInputBlock) in
            
            guard let self = self else { return kAudioUnitErr_NoConnection }
            
            // Pull input audio
            var pullFlags = AudioUnitRenderActionFlags(rawValue: 0)
            let inputStatus = pullInputBlock?(&pullFlags, timestamp, frameCount, 0, outputData)
            
            if let error = inputStatus, error != noErr {
                return error
            }
            
            // Process audio
            self.processAudio(outputData: outputData, frameCount: frameCount)
            
            return noErr
        }
    }
    
    private func processAudio(outputData: UnsafeMutablePointer<AudioBufferList>, frameCount: UInt32) {
        let ablPointer = UnsafeMutableAudioBufferListPointer(outputData)
        
        guard let preset = currentPreset else {
            // Bypass processing if no preset
            return
        }
        
        // Get parameter values
        let mixAmount = mixParameter.value / 100.0 // Convert to 0.0-1.0
        let gainLinear = pow(10.0, gainParameter.value / 20.0) // Convert dB to linear
        
        // Process each channel
        for buffer in ablPointer {
            guard let data = buffer.mData?.assumingMemoryBound(to: Float.self) else { continue }
            
            // Apply mastering processing based on preset
            for frame in 0..<Int(frameCount) {
                let inputSample = data[frame]
                
                // Apply preset-based processing
                var processedSample = processSampleWithPreset(inputSample, preset: preset)
                
                // Apply gain
                processedSample *= Float(gainLinear)
                
                // Mix dry/wet signal
                let outputSample = inputSample * Float(1.0 - mixAmount) + processedSample * Float(mixAmount)
                
                // Anti-aliasing and soft clipping
                data[frame] = softClip(outputSample)
            }
        }
    }
    
    private func processSampleWithPreset(_ sample: Float, preset: VocalPreset) -> Float {
        var output = sample
        
        // Apply EQ (simplified)
        output = applyEQ(sample: output, settings: preset.eqSettings)
        
        // Apply compression (simplified)
        output = applyCompression(sample: output, settings: preset.compressionSettings)
        
        // Apply saturation if needed
        if preset.effectSettings.saturationAmount > 0 {
            output = applySaturation(sample: output, amount: preset.effectSettings.saturationAmount)
        }
        
        return output
    }
    
    // MARK: - DSP Functions
    
    private func applyEQ(sample: Float, settings: VocalPreset.EQSettings) -> Float {
        // Simplified EQ processing - in a real implementation, use proper filters
        var output = sample
        
        // High-pass filter simulation
        if settings.highPassFreq > 20 {
            output *= 0.9 // Simplified high-pass effect
        }
        
        // Presence boost simulation
        if settings.midGain1 > 0 {
            output *= (1.0 + settings.midGain1 / 100.0)
        }
        
        // High shelf simulation
        if settings.highShelfGain != 0 {
            output *= (1.0 + settings.highShelfGain / 200.0)
        }
        
        return output
    }
    
    private func applyCompression(sample: Float, settings: VocalPreset.CompressionSettings) -> Float {
        // Simplified compressor
        let threshold = settings.threshold / 100.0
        let ratio = settings.ratio
        let makeupGain = pow(10.0, settings.makeupGain / 20.0)
        
        let inputLevel = abs(sample)
        
        if inputLevel > threshold {
            let excessLevel = inputLevel - threshold
            let compressedExcess = excessLevel / ratio
            let outputLevel = threshold + compressedExcess
            let compressionRatio = outputLevel / inputLevel
            return sample * compressionRatio * Float(makeupGain)
        }
        
        return sample * Float(makeupGain)
    }
    
    private func applySaturation(sample: Float, amount: Float) -> Float {
        let drive = 1.0 + (amount * 3.0) // Increase saturation
        let driven = sample * drive
        
        // Soft saturation curve
        return driven / (1.0 + abs(driven))
    }
    
    private func softClip(_ sample: Float) -> Float {
        let threshold: Float = 0.9
        if abs(sample) > threshold {
            let sign = sample > 0 ? 1.0 : -1.0
            return sign * (threshold + (abs(sample) - threshold) / (1.0 + abs(sample) - threshold))
        }
        return sample
    }
}

// MARK: - Factory Presets Support

extension LogicMasteringAU {
    public override var supportsUserPresets: Bool { return true }
    
    public override func presetState(for preset: AUAudioUnitPreset) throws -> [String : Any] {
        var state: [String: Any] = [:]
        
        if let parameterTree = parameterTree {
            state = parameterTree.allParameterValues
        }
        
        state["presetIndex"] = preset.number
        return state
    }
    
    public override var currentPreset: AUAudioUnitPreset? {
        didSet {
            if let preset = currentPreset {
                presetParameter.value = AUValue(preset.number)
                selectPreset(index: preset.number)
            }
        }
    }
}