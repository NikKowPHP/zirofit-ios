#!/bin/bash

# ZiroFit Development Environment Setup Script
# This script sets up the development environment with all necessary tools

echo "🚀 Setting up ZiroFit development environment..."

# Check if Homebrew is installed
if ! command -v brew &> /dev/null; then
    echo "🔧 Installing Homebrew..."
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    
    # Add Homebrew to PATH for this session
    if [ -f "/opt/homebrew/bin/brew" ]; then
        eval "$(/opt/homebrew/bin/brew shellenv)"
    elif [ -f "/usr/local/bin/brew" ]; then
        eval "$(/usr/local/bin/brew shellenv)"
    fi
fi

# Install SwiftLint if not installed
if ! command -v swiftlint &> /dev/null; then
    echo "📦 Installing SwiftLint..."
    brew install swiftlint
else
    echo "✅ SwiftLint is already installed"
fi

# Install SwiftFormat if not installed
if ! command -v swiftformat &> /dev/null; then
    echo "🎨 Installing SwiftFormat..."
    brew install swiftformat
else
    echo "✅ SwiftFormat is already installed"
fi

# Install Bundler if not installed
if ! command -v bundle &> /dev/null; then
    echo "💎 Installing Bundler..."
    gem install bundler
else
    echo "✅ Bundler is already installed"
fi

# Install Fastlane if not installed
if ! command -v fastlane &> /dev/null; then
    echo "🚀 Installing Fastlane..."
    brew install fastlane
else
    echo "✅ Fastlane is already installed"
fi

# Install CocoaPods if not installed
if ! command -v pod &> /dev/null; then
    echo "📦 Installing CocoaPods..."
    gem install cocoapods
else
    echo "✅ CocoaPods is already installed"
fi

# Install project dependencies
echo "📦 Installing project dependencies..."
cd "$(dirname "$0")/.."

# Install Ruby dependencies
if [ -f "Gemfile" ]; then
    echo "💎 Installing Ruby gems..."
    bundle install
fi

# Install iOS dependencies
if [ -f "Podfile" ]; then
    echo "📱 Installing CocoaPods..."
    pod install
fi

# Make pre-commit hook executable
if [ -f ".git/hooks/pre-commit" ]; then
    chmod +x .git/hooks/pre-commit
    echo "🔧 Pre-commit hook is ready"
fi

echo ""
echo "✨ Setup complete! All tools are installed and configured."
echo "You can now open ZiroFit.xcworkspace and start developing!"
echo ""
echo "Available commands:"
echo "  fastlane test    - Run tests"
echo "  fastlane beta    - Deploy to TestFlight"
echo "  fastlane release - Release to App Store"
echo "  swiftformat .    - Format all Swift files"
echo "  swiftlint        - Run SwiftLint"

# Open the project in Xcode if it exists
if [ -d "ZiroFit.xcworkspace" ]; then
    read -p "Would you like to open the project in Xcode now? (y/n) " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        open ZiroFit.xcworkspace
    fi
fi
