# Logic Pro X Mastering Tool - Music Engineering Specification

## Audio Engineering Philosophy

### Core Principles
1. **Transparency First**: Enhance without destroying the original character
2. **Context-Aware Processing**: Different treatment for verses, hooks, ad-libs
3. **Genre-Specific Standards**: Respect the sonic expectations of each style
4. **Dynamic Preservation**: Avoid over-compression and lifeless mixes
5. **Frequency Balance**: Achieve clarity without harshness

## Vocal Processing Chain Architecture

### Standard Signal Flow
```
Input → Gain Staging → Surgical EQ → Compression → Tonal EQ → 
Saturation → De-essing → Spatial Effects → Bus Send → Limiting
```

### Logic Pro X Plugin Mapping

#### 1. Gain Staging & Correction
- **Gain Plugin**: Input optimization (-18 to -12 dBFS)
- **Pitch Correction**: 
  - Default speed: 65-80ms (natural)
  - Travis Scott preset: 0-20ms (hard tune)
  - Flex Pitch for manual correction

#### 2. Surgical EQ (Channel EQ)
- **Cut Frequencies**:
  - Room resonances (200-500 Hz, narrow Q)
  - Nasal frequencies (800-1.5k Hz, mild cut)
  - Harsh sibilance (5-8k Hz, dynamic)
- **High-pass Filter**: 80-120 Hz (vocal dependent)

#### 3. Compression Strategy
- **Compressor Plugin Settings**:
  - Ratio: 3:1 to 4:1 (general)
  - Attack: 5-15ms (preserve transients)
  - Release: 40-80ms (auto-release engaged)
  - Knee: Soft (0.5-1.0)
- **Multiband Compression** (Multipressor):
  - Low (80-250 Hz): Light control
  - Mid (250-2k Hz): Main body control
  - High-mid (2k-8k Hz): Presence management
  - High (8k+ Hz): Air/brightness control

#### 4. Tonal Shaping (Linear Phase EQ)
- **Enhancement Curves**:
  - Presence boost: 3-5k Hz (+2-4 dB, wide Q)
  - Air/breathiness: 10-15k Hz (shelf, +2-3 dB)
  - Warmth: 200-400 Hz (+1-2 dB, careful)
  - Clarity: 1.5-2.5k Hz (mild boost)

## Artist Style Presets - Detailed Parameters

### Travis Scott Preset
```
Signal Chain:
1. Gain → AutoTune (Speed: 0, Humanize: 0)
2. Channel EQ (Heavy low-mid cuts, dark tone)
3. Compressor (Heavy, 6:1, fast attack)
4. Tape Delay (1/8 dotted, 15% mix)
5. ChromaVerb (Long hall, 25% mix)
6. Distortion (Subtle tube saturation)
7. Echo (Feedback automation for throws)

Key Characteristics:
- Dark, muddy aesthetic (intentional)
- Heavy autotune with formant shifting
- Layered delays and reverbs
- Aggressive compression
- Low-end emphasis (100-250 Hz)
```

### Lil Uzi Vert Preset
```
Signal Chain:
1. Gain → Pitch Correction (Speed: 30ms)
2. Channel EQ (Bright, present)
3. Compressor (Moderate, 4:1)
4. Exciter (High frequency enhancement)
5. Delay (1/16 note, stereo bounce)
6. Space Designer (Medium room)
7. Limiter (Aggressive, modern loudness)

Key Characteristics:
- Bright, cutting presence
- Melodic autotune (not robotic)
- Wide stereo image
- Crystal clear high-end
- Punchy mid-range (2-4k Hz)
```

### Drake Preset
```
Signal Chain:
1. Gain → Subtle Pitch Correction
2. Channel EQ (Natural warmth)
3. Vintage Console EQ (API/Neve emulation)
4. Compressor (Smooth, 3:1, slow attack)
5. ChromaVerb (Subtle room)
6. Tape Delay (Throw effects)
7. Vintage Console (Analog summing)

Key Characteristics:
- Natural, warm vocal tone
- Minimal processing aesthetic
- Sitting "in" the mix, not on top
- Smooth compression
- Vintage analog color
```

## Beat & Instrumental Processing

### Beat Analysis Parameters
- **Frequency Spectrum**: Identify fundamental frequencies
- **Transient Detection**: Kick, snare, hi-hat isolation
- **Stereo Width**: Mono compatibility check
- **Dynamic Range**: Prevent over-limiting

### Mix Bus Processing
```
Master Chain:
1. Linear Phase EQ (Gentle mix shaping)
2. Multipressor (Glue compression)
3. Tape Delay (Vintage warmth)
4. Exciter (Harmonic enhancement)
5. Adaptive Limiter (Transparent limiting)
```

## Vocal-Beat Relationship

### Frequency Allocation
```
Frequency Range    | Beat Priority | Vocal Priority
---------------------------------------------------
20-80 Hz          | HIGH (Kick)   | NONE
80-250 Hz         | HIGH (Bass)   | LOW
250-500 Hz        | MEDIUM        | MEDIUM
500-2k Hz         | LOW           | HIGH (Body)
2k-5k Hz          | MEDIUM (Snap) | HIGH (Presence)
5k-10k Hz         | HIGH (Hats)   | MEDIUM
10k-20k Hz        | MEDIUM (Air)  | HIGH (Breathiness)
```

### Dynamic Interaction
- **Sidechain Compression**: Duck beat during vocal phrases
- **Frequency Ducking**: EQ automation for clarity
- **Stereo Placement**: Center vocals, wide beats
- **Volume Automation**: -3dB on beat during verses

## Logic Pro X Specific Features

### Track Stack Organization
```
Vocal Stack:
├── Lead Vocal
├── Doubles (panned L/R, -6dB)
├── Ad-libs (wide stereo, -8dB)
├── Harmonies (stacked, -10dB)
└── Vocal Bus (shared processing)
```

### Smart Controls Mapping
- **Macro 1**: Vocal Brightness (EQ + Exciter)
- **Macro 2**: Compression Amount (Threshold + Makeup)
- **Macro 3**: Effect Depth (Reverb + Delay sends)
- **Macro 4**: Overall Mix (Vocal/Beat balance)

### Automation Strategies
- **Verse-Chorus Dynamics**: +2dB lift on chorus
- **Breath Control**: Volume dips on breaths
- **Sibilance Riding**: De-esser automation
- **Effect Throws**: Delay/Reverb sends on phrase ends

## Technical Standards

### Loudness Targets
- **Streaming**: -14 LUFS (Spotify/Apple Music)
- **Hip-Hop/Trap**: -8 to -10 LUFS (competitive)
- **R&B/Melodic**: -11 to -13 LUFS (dynamic)
- **True Peak**: -1.0 dBTP maximum

### Frequency Response
- **20 Hz**: -3dB (high-pass filtering)
- **50-250 Hz**: Controlled, not muddy
- **250-2k Hz**: Clear, defined body
- **2k-8k Hz**: Present but not harsh
- **8k-20k Hz**: Open, airy (genre-dependent)

## Problem Detection & Solutions

### Common Issues & Fixes

#### 1. Muddy Vocals
- **Detection**: Buildup at 200-500 Hz
- **Solution**: Surgical cuts with narrow Q
- **Plugin**: Channel EQ with analyzer

#### 2. Harsh Sibilance
- **Detection**: Peaks at 5-8k Hz
- **Solution**: De-esser or dynamic EQ
- **Plugin**: DeEsser 2 or Multipressor

#### 3. Boxy Sound
- **Detection**: Resonance at 400-900 Hz
- **Solution**: Gentle, wide cut
- **Plugin**: Linear Phase EQ

#### 4. Lack of Presence
- **Detection**: Dull, buried in mix
- **Solution**: Boost 3-5k Hz, compress gently
- **Plugin**: Vintage Console EQ

#### 5. Phase Issues
- **Detection**: Hollow sound, cancellation
- **Solution**: Check phase correlation
- **Plugin**: Direction Mixer, Correlation Meter

## Quality Assurance Checklist

### Pre-Processing
- [ ] Check input levels (-18 to -12 dBFS)
- [ ] Identify track type (lead, double, ad-lib)
- [ ] Analyze existing plugin chain
- [ ] Detect tempo and key
- [ ] Check phase correlation

### During Processing
- [ ] A/B comparison every 30 seconds
- [ ] Monitor on multiple systems
- [ ] Check mono compatibility
- [ ] Watch for over-processing
- [ ] Preserve dynamic range

### Post-Processing
- [ ] LUFS measurement
- [ ] True peak detection
- [ ] Frequency spectrum analysis
- [ ] Stereo field check
- [ ] Export at correct sample rate

## Machine Learning Training Data

### Required Reference Tracks
1. **Genre Categories** (100 tracks each):
   - Modern Trap
   - Melodic Rap
   - R&B/Soul
   - Pop Rap
   - Underground/SoundCloud

2. **Processing Examples**:
   - Raw vs. Processed pairs
   - Multi-genre same vocal
   - Different mic responses
   - Room acoustics variations

3. **Parameter Mappings**:
   - Professional mix settings
   - Genre-specific EQ curves
   - Compression ratios by style
   - Effect send levels

## Advanced Features

### Adaptive Processing
- **Verse vs. Chorus**: Different compression ratios
- **Emotional Content**: Aggression = more compression
- **Frequency Masking**: Automatic EQ adjustment
- **Loudness Matching**: Consistent perceived volume

### Intelligent Suggestions
- "Vocal sounds boxy, consider cutting 600 Hz"
- "High-end harshness detected, apply de-essing"
- "Beat masking vocals at 1k Hz, apply ducking"
- "Consider adding warmth with tape saturation"

## Professional Tips Implementation

### Vocal Production Tricks
1. **Telephone Effect**: Band-pass filter for emphasis
2. **Doubling Effect**: Micro-delay + pitch shift
3. **Width Enhancement**: Haas effect on harmonies
4. **Vintage Warmth**: Tape saturation at 30%
5. **Modern Brightness**: Parallel excitement

### Mix Cohesion
- **Bus Compression**: Glue all elements
- **Shared Reverb**: Common space for all tracks
- **Harmonic Series**: Enhance related frequencies
- **Stereo Balance**: L/R correlation check
- **Frequency Slots**: Each element owns space