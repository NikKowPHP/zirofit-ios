# ZiroFit - iOS App

[![Swift](https://img.shields.io/badge/Swift-5.5-orange.svg)](https://swift.org/)
[![Platform](https://img.shields.io/badge/Platform-iOS%2015+-blue.svg)](https://developer.apple.com/ios/)
[![License](https://img.shields.io/badge/License-MIT-lightgrey.svg)](LICENSE)
[![Code of Conduct](https://img.shields.io/badge/Contributor%20Covenant-2.1-4baaaa.svg)](CODE_OF_CONDUCT.md)

ZiroFit is a fitness tracking application that helps users track their workouts, nutrition, and health metrics in one place.

## ✨ Features

- 🏋️‍♂️ Workout tracking
- 🍎 Nutrition logging
- 📊 Health metrics dashboard
- 🔄 Sync across devices
- 🎯 Personalized goals
- 📱 Beautiful, intuitive UI

## 🚀 Getting Started

### Prerequisites

- Xcode 14.0+
- iOS 15.0+
- Swift 5.5+
- CocoaPods 1.11.0+

### Installation

1. **Clone the repository**
   ```bash
   git clone https://github.com/yourusername/ziro-fit-ios.git
   cd ziro-fit-ios
   ```

2. **Install dependencies**
   ```bash
   # Install system dependencies
   brew bundle
   
   # Install Ruby dependencies
   bundle install
   
   # Install iOS dependencies
   pod install
   ```

3. **Open the workspace**
   ```bash
   open ZiroFit.xcworkspace
   ```

4. **Build and run**
   - Select the `ZiroFit` scheme
   - Choose a simulator or device
   - Press `Cmd + R` to build and run

## 🛠 Development

### Code Style

We use SwiftLint and SwiftFormat to maintain consistent code style. These run automatically as pre-commit hooks.

- Run SwiftLint manually:
  ```bash
  swiftlint
  ```

- Format code with SwiftFormat:
  ```bash
  swiftformat .
  ```

### Testing

Run all tests:
```bash
fastlane test
```

### Project Structure

```
ZiroFit/
├── ZiroFit/              # Main application target
│   ├── App/             # AppDelegate, SceneDelegate, etc.
│   ├── Models/          # Data models
│   ├── ViewModels/      # ViewModels
│   ├── Views/           # SwiftUI views
│   │   ├── Common/      # Reusable components
│   │   └── Screens/     # Main screens
│   ├── Services/        # Network and other services
│   └── Resources/       # Assets, Localization, etc.
├── ZiroFitTests/        # Unit tests
├── ZiroFitUITests/      # UI tests
└── fastlane/            # Fastlane configuration
```

## 📦 Dependencies

- **Alamofire** - Networking
- **Realm** - Local database
- **SwiftUICharts** - Data visualization
- **KeychainAccess** - Secure storage
- **SwiftLint** - Code style
- **SwiftFormat** - Code formatting

## 🤝 Contributing

We welcome contributions! Please read our [Contributing Guidelines](CONTRIBUTING.md) to get started.

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/AmazingFeature`)
3. Commit your changes (`git commit -m 'Add some AmazingFeature'`)
4. Push to the branch (`git push origin feature/AmazingFeature`)
5. Open a Pull Request

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 👏 Acknowledgments

- [SwiftUI](https://developer.apple.com/xcode/swiftui/)
- [Fastlane](https://fastlane.tools/)
- [SwiftLint](https://github.com/realm/SwiftLint)
- [SwiftFormat](https://github.com/nicklockwood/SwiftFormat)
