# ZiroFit Development Guide

Welcome to the ZiroFit iOS project! This guide will help you set up your development environment and understand our development workflow.

## 🚀 Quick Start

1. **Clone the repository**
   ```bash
   git clone <repository-url>
   cd ziro-fit-ios
   ```

2. **Run the setup script**
   ```bash
   ./scripts/setup.sh
   ```
   This will install all necessary tools and dependencies.

3. **Open the project**
   ```bash
   open ZiroFit.xcworkspace
   ```

## 🛠 Development Tools

### Required Tools

- Xcode 14.0+
- Ruby 2.7+
- Bundler (`gem install bundler`)
- CocoaPods (`gem install cocoapods`)
- SwiftLint (`brew install swiftlint`)
- SwiftFormat (`brew install swiftformat`)
- Fastlane (`brew install fastlane`)

### Recommended Tools

- [SwiftLint](https://github.com/realm/SwiftLint) - For code style enforcement
- [SwiftFormat](https://github.com/nicklockwood/SwiftFormat) - For code formatting
- [CocoaPods](https://cocoapods.org/) - For dependency management
- [Fastlane](https://fastlane.tools/) - For building and deploying

## 🔄 Development Workflow

### Branching Strategy

We use Git Flow for our branching strategy:
- `main` - Production code
- `develop` - Development branch
- `feature/` - Feature branches
- `bugfix/` - Bug fixes
- `release/` - Release preparation

### Code Style

- Follow [Swift API Design Guidelines](https://swift.org/documentation/api-design-guidelines/)
- Use 4 spaces for indentation
- Maximum line length: 120 characters
- Use `camelCase` for variables and functions
- Use `PascalCase` for types and protocols

### Git Hooks

We use pre-commit hooks to ensure code quality:
- Runs SwiftLint for style checking
- Checks SwiftFormat for consistent formatting
- Prevents commits with failing checks

To bypass the pre-commit hook (only when necessary):
```bash
git commit --no-verify -m "Your commit message"
```

## 🧪 Testing

### Running Tests

```bash
# Run all tests
fastlane test

# Run unit tests
fastlane unit_test

# Run UI tests
fastlane ui_test

# Run visual regression tests
fastlane visual_tests
```

### Code Coverage

We aim for at least 80% code coverage. To check coverage:

```bash
fastlane slather
```

## 🚀 Deployment

### Beta Testing (TestFlight)

```bash
fastlane beta
```

### App Store Release

```bash
fastlane release
```

## 🔧 Troubleshooting

### Common Issues

1. **CocoaPods Issues**
   ```bash
   rm -rf Pods/
   pod deintegrate
   pod install
   ```

2. **SwiftLint/SwiftFormat Not Found**
   ```bash
   brew update
   brew install swiftlint swiftformat
   ```

3. **Xcode Cache Issues**
   ```
   rm -rf ~/Library/Developer/Xcode/DerivedData/
   ```

## 🤝 Contributing

1. Create a feature branch from `develop`
2. Make your changes
3. Run tests and ensure they pass
4. Submit a pull request to `develop`

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.
