import CoreAudioKit
import AudioToolbox
import Cocoa

public class LogicMasteringAUViewController: AUViewController, AUAudioUnitFactory {
    
    var audioUnit: LogicMasteringAU? {
        didSet {
            if let audioUnit = audioUnit {
                setupUI()
                connectParametersToUI()
            }
        }
    }
    
    // UI Elements
    @IBOutlet weak var presetPopup: NSPopUpButton!
    @IBOutlet weak var mixSlider: NSSlider!
    @IBOutlet weak var gainSlider: NSSlider!
    @IBOutlet weak var mixLabel: NSTextField!
    @IBOutlet weak var gainLabel: NSTextField!
    @IBOutlet weak var titleLabel: NSTextField!
    @IBOutlet weak var presetDescriptionLabel: NSTextField!
    
    // Parameters
    private var mixParameter: AUParameter?
    private var gainParameter: AUParameter?
    private var presetParameter: AUParameter?
    
    public override func viewDidLoad() {
        super.viewDidLoad()
        
        // Set the view size
        preferredContentSize = NSSize(width: 400, height: 300)
        
        // Setup UI if we don't have outlets (programmatic UI)
        if presetPopup == nil {
            setupProgrammaticUI()
        }
    }
    
    // MARK: - AUAudioUnitFactory Protocol
    
    public func createAudioUnit(with componentDescription: AudioComponentDescription) throws -> AUAudioUnit {
        audioUnit = try LogicMasteringAU(componentDescription: componentDescription)
        return audioUnit!
    }
    
    // MARK: - UI Setup
    
    private func setupProgrammaticUI() {
        let containerView = NSView(frame: NSRect(x: 0, y: 0, width: 400, height: 300))
        containerView.wantsLayer = true
        containerView.layer?.backgroundColor = NSColor.controlBackgroundColor.cgColor
        
        // Title
        let title = NSTextField(labelWithString: "Logic Mastering")
        title.font = NSFont.systemFont(ofSize: 18, weight: .semibold)
        title.textColor = NSColor.labelColor
        title.frame = NSRect(x: 20, y: 250, width: 360, height: 25)
        containerView.addSubview(title)
        titleLabel = title
        
        // Preset selector
        let presetLabel = NSTextField(labelWithString: "Mastering Preset:")
        presetLabel.font = NSFont.systemFont(ofSize: 12)
        presetLabel.frame = NSRect(x: 20, y: 215, width: 120, height: 20)
        containerView.addSubview(presetLabel)
        
        let popup = NSPopUpButton(frame: NSRect(x: 150, y: 210, width: 230, height: 25))
        popup.addItems(withTitles: [
            "Travis Scott - Dark & Atmospheric",
            "Lil Uzi Vert - Bright & Melodic",
            "Drake - Warm & Natural", 
            "Future - Mumble & Atmospheric",
            "Clean & Clear",
            "Warm & Vintage",
            "Bright & Modern",
            "Aggressive & Punchy"
        ])
        popup.target = self
        popup.action = #selector(presetChanged(_:))
        containerView.addSubview(popup)
        presetPopup = popup
        
        // Preset description
        let description = NSTextField(labelWithString: "Bright, melodic autotune with clarity and energy")
        description.font = NSFont.systemFont(ofSize: 11)
        description.textColor = NSColor.secondaryLabelColor
        description.frame = NSRect(x: 20, y: 180, width: 360, height: 20)
        containerView.addSubview(description)
        presetDescriptionLabel = description
        
        // Mix control
        let mixLabelField = NSTextField(labelWithString: "Mix: 100%")
        mixLabelField.font = NSFont.systemFont(ofSize: 12)
        mixLabelField.frame = NSRect(x: 20, y: 140, width: 80, height: 20)
        containerView.addSubview(mixLabelField)
        mixLabel = mixLabelField
        
        let mixSliderControl = NSSlider(frame: NSRect(x: 110, y: 140, width: 270, height: 20))
        mixSliderControl.minValue = 0.0
        mixSliderControl.maxValue = 100.0
        mixSliderControl.doubleValue = 100.0
        mixSliderControl.target = self
        mixSliderControl.action = #selector(mixSliderChanged(_:))
        containerView.addSubview(mixSliderControl)
        mixSlider = mixSliderControl
        
        // Gain control
        let gainLabelField = NSTextField(labelWithString: "Gain: 0.0 dB")
        gainLabelField.font = NSFont.systemFont(ofSize: 12)
        gainLabelField.frame = NSRect(x: 20, y: 100, width: 80, height: 20)
        containerView.addSubview(gainLabelField)
        gainLabel = gainLabelField
        
        let gainSliderControl = NSSlider(frame: NSRect(x: 110, y: 100, width: 270, height: 20))
        gainSliderControl.minValue = -20.0
        gainSliderControl.maxValue = 20.0
        gainSliderControl.doubleValue = 0.0
        gainSliderControl.target = self
        gainSliderControl.action = #selector(gainSliderChanged(_:))
        containerView.addSubview(gainSliderControl)
        gainSlider = gainSliderControl
        
        // Instructions
        let instructions = NSTextField(labelWithString: "Select a mastering preset and adjust mix/gain to taste")
        instructions.font = NSFont.systemFont(ofSize: 11)
        instructions.textColor = NSColor.tertiaryLabelColor
        instructions.frame = NSRect(x: 20, y: 50, width: 360, height: 20)
        containerView.addSubview(instructions)
        
        // Info
        let info = NSTextField(labelWithString: "Real-time mastering processing • Mix: dry/wet • Gain: output level")
        info.font = NSFont.systemFont(ofSize: 10)
        info.textColor = NSColor.quaternaryLabelColor
        info.frame = NSRect(x: 20, y: 20, width: 360, height: 20)
        containerView.addSubview(info)
        
        view = containerView
    }
    
    private func setupUI() {
        guard let audioUnit = audioUnit else { return }
        
        // Set default preset
        presetPopup?.selectItem(at: 1) // Default to Lil Uzi Vert
        updatePresetDescription(index: 1)
    }
    
    private func connectParametersToUI() {
        guard let audioUnit = audioUnit else { return }
        guard let parameterTree = audioUnit.parameterTree else { return }
        
        // Get parameters
        mixParameter = parameterTree.parameter(withAddress: 1)
        gainParameter = parameterTree.parameter(withAddress: 2)
        presetParameter = parameterTree.parameter(withAddress: 3)
        
        // Set initial values
        if let mixParam = mixParameter {
            mixSlider?.doubleValue = Double(mixParam.value)
            updateMixLabel(mixParam.value)
        }
        
        if let gainParam = gainParameter {
            gainSlider?.doubleValue = Double(gainParam.value)
            updateGainLabel(gainParam.value)
        }
        
        if let presetParam = presetParameter {
            presetPopup?.selectItem(at: Int(presetParam.value))
            updatePresetDescription(index: Int(presetParam.value))
        }
        
        // Set up parameter observers
        setupParameterObservers()
    }
    
    private func setupParameterObservers() {
        guard let parameterTree = audioUnit?.parameterTree else { return }
        
        parameterTree.implementorValueObserver = { [weak self] parameter, value in
            DispatchQueue.main.async {
                self?.parameterChanged(parameter: parameter, value: value)
            }
        }
    }
    
    // MARK: - Parameter Updates
    
    private func parameterChanged(parameter: AUParameter, value: AUValue) {
        switch parameter.address {
        case 1: // Mix
            mixSlider?.doubleValue = Double(value)
            updateMixLabel(value)
        case 2: // Gain
            gainSlider?.doubleValue = Double(value)
            updateGainLabel(value)
        case 3: // Preset
            presetPopup?.selectItem(at: Int(value))
            updatePresetDescription(index: Int(value))
        default:
            break
        }
    }
    
    private func updateMixLabel(_ value: AUValue) {
        mixLabel?.stringValue = String(format: "Mix: %.0f%%", value)
    }
    
    private func updateGainLabel(_ value: AUValue) {
        gainLabel?.stringValue = String(format: "Gain: %.1f dB", value)
    }
    
    private func updatePresetDescription(index: Int) {
        let descriptions = [
            "Heavy autotune, dark atmosphere, compressed and saturated",
            "Bright, melodic autotune with clarity and energy",
            "Warm, natural vocals with subtle processing",
            "Heavy effects, mumble-style processing",
            "Transparent processing for clear vocals",
            "Analog warmth with vintage character",
            "Crystal clear with modern presence",
            "Hard-hitting vocals with aggressive processing"
        ]
        
        if index < descriptions.count {
            presetDescriptionLabel?.stringValue = descriptions[index]
        }
    }
    
    // MARK: - UI Actions
    
    @objc private func presetChanged(_ sender: NSPopUpButton) {
        let selectedIndex = sender.indexOfSelectedItem
        presetParameter?.setValue(AUValue(selectedIndex), originator: nil)
        updatePresetDescription(index: selectedIndex)
    }
    
    @objc private func mixSliderChanged(_ sender: NSSlider) {
        let value = AUValue(sender.doubleValue)
        mixParameter?.setValue(value, originator: nil)
        updateMixLabel(value)
    }
    
    @objc private func gainSliderChanged(_ sender: NSSlider) {
        let value = AUValue(sender.doubleValue)
        gainParameter?.setValue(value, originator: nil)
        updateGainLabel(value)
    }
}