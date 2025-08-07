#!/bin/bash

echo "🎛️ Logic Mastering AU - Xcode Project Setup"
echo "============================================"

# Check if Xcode project directory is provided
if [ $# -eq 0 ]; then
    echo "Usage: ./setup-xcode-project.sh /path/to/your/LogicMasteringAU/project"
    echo ""
    echo "Steps:"
    echo "1. Create a new Xcode project (Audio Unit Extension)"
    echo "2. Run this script with the path to your project directory"
    echo ""
    exit 1
fi

PROJECT_DIR="$1"
SOURCE_DIR="LogicMasteringAU"

if [ ! -d "$PROJECT_DIR" ]; then
    echo "❌ Project directory not found: $PROJECT_DIR"
    echo "Please create the Xcode project first and provide the correct path"
    exit 1
fi

if [ ! -d "$SOURCE_DIR" ]; then
    echo "❌ Source directory not found: $SOURCE_DIR"
    echo "Make sure you're running this from the logic-mastering-tool directory"
    exit 1
fi

echo "📂 Copying files to Xcode project..."

# Find the main target directory
AU_TARGET_DIR=$(find "$PROJECT_DIR" -name "*.swift" -path "*/LogicMasteringAU/*" | head -1 | xargs dirname)

if [ -z "$AU_TARGET_DIR" ]; then
    echo "❌ Could not find Audio Unit target directory"
    echo "Make sure your Xcode project has a LogicMasteringAU target"
    exit 1
fi

echo "🎯 Target directory: $AU_TARGET_DIR"

# Copy our Audio Unit files
echo "📋 Copying Audio Unit files..."
cp "$SOURCE_DIR/LogicMasteringAU.swift" "$AU_TARGET_DIR/" || echo "⚠️  Could not copy LogicMasteringAU.swift"
cp "$SOURCE_DIR/LogicMasteringAUViewController.swift" "$AU_TARGET_DIR/" || echo "⚠️  Could not copy LogicMasteringAUViewController.swift" 
cp "$SOURCE_DIR/PresetManager.swift" "$AU_TARGET_DIR/" || echo "⚠️  Could not copy PresetManager.swift"
cp "$SOURCE_DIR/MasteringEngine.swift" "$AU_TARGET_DIR/" || echo "⚠️  Could not copy MasteringEngine.swift"
cp "$SOURCE_DIR/LogicMasteringAUFactory.swift" "$AU_TARGET_DIR/" || echo "⚠️  Could not copy LogicMasteringAUFactory.swift"

# Copy configuration files
echo "⚙️  Copying configuration files..."
cp "$SOURCE_DIR/Info.plist" "$AU_TARGET_DIR/" || echo "⚠️  Could not copy Info.plist"
cp "$SOURCE_DIR/LogicMasteringAU.entitlements" "$AU_TARGET_DIR/" || echo "⚠️  Could not copy entitlements"

echo ""
echo "✅ Setup complete!"
echo ""
echo "📝 Next steps:"
echo "1. Open your Xcode project"
echo "2. Add the new files to your project (drag them into the Xcode navigator)"
echo "3. Build the project (⌘+B)"
echo "4. The Audio Unit will be installed automatically"
echo "5. Open Logic Pro and look for 'Logic Mastering' in Audio FX"
echo ""
echo "🎵 Ready to master your tracks!"