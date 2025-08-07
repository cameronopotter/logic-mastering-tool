import AudioToolbox
import CoreAudioKit

@_cdecl("LogicMasteringAUFactory")
public func LogicMasteringAUFactory(componentDescription: AudioComponentDescription) -> UnsafeMutableRawPointer? {
    return Unmanaged.passRetained(LogicMasteringAU()).toOpaque()
}