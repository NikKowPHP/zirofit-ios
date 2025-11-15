# Contributing to ZiroFit

Thank you for your interest in contributing to ZiroFit! We appreciate your time and effort in helping us improve the project.

## 📋 Table of Contents

- [Code of Conduct](#code-of-conduct)
- [Getting Started](#-getting-started)
- [Development Workflow](#-development-workflow)
- [Code Style](#-code-style)
- [Pull Request Process](#-pull-request-process)
- [Reporting Bugs](#-reporting-bugs)
- [Feature Requests](#-feature-requests)
- [Code Review Process](#-code-review-process)

## Code of Conduct

By participating in this project, you agree to abide by our [Code of Conduct](CODE_OF_CONDUCT.md). Please read it before making any contributions.

## 🚀 Getting Started

1. **Fork** the repository on GitHub
2. **Clone** your fork locally
   ```bash
   git clone https://github.com/your-username/ziro-fit-ios.git
   cd ziro-fit-ios
   ```
3. **Set up** the development environment
   ```bash
   ./scripts/setup.sh
   ```
4. **Create a branch** for your changes
   ```bash
   git checkout -b feature/your-feature-name
   ```

## 🔄 Development Workflow

1. **Sync** with the main repository
   ```bash
   git remote add upstream https://github.com/original-owner/ziro-fit-ios.git
   git fetch upstream
   git merge upstream/develop
   ```

2. **Make your changes** following the code style guide

3. **Run tests** to ensure nothing is broken
   ```bash
   fastlane test
   ```

4. **Commit your changes** with a clear message
   ```bash
   git commit -m "feat: add new feature"
   ```

5. **Push** to your fork
   ```bash
   git push origin feature/your-feature-name
   ```

6. **Open a Pull Request** against the `develop` branch

## 🎨 Code Style

- Follow the [Swift API Design Guidelines](https://swift.org/documentation/api-design-guidelines/)
- Use 4 spaces for indentation
- Maximum line length: 120 characters
- Use `camelCase` for variables and functions
- Use `PascalCase` for types and protocols
- Document all public interfaces
- Write unit tests for new features

### Linting and Formatting

We use SwiftLint and SwiftFormat to maintain code quality. These run automatically as pre-commit hooks.

## 🔍 Pull Request Process

1. Ensure any install or build dependencies are removed before the end of the layer when doing a build.
2. Update the README.md with details of changes to the interface, including new environment variables, exposed ports, useful file locations, and container parameters.
3. Increase the version numbers in any examples files and the README.md to the new version that this Pull Request would represent. The versioning scheme we use is [SemVer](http://semver.org/).
4. You may merge the Pull Request in once you have the sign-off of two other developers, or if you do not have permission to do that, you may request the second reviewer to merge it for you.

## 🐛 Reporting Bugs

Please use GitHub Issues to report bugs. Include the following information:

- **Description**: A clear and concise description of the bug
- **Steps to Reproduce**: Steps to reproduce the behavior
- **Expected Behavior**: What you expected to happen
- **Actual Behavior**: What actually happens
- **Screenshots**: If applicable, add screenshots to help explain your problem
- **Environment**: Device, iOS version, Xcode version, etc.
- **Additional Context**: Any other relevant information

## 🚀 Feature Requests

We welcome feature requests! Please open an issue and label it as "enhancement". Include:

- A clear and descriptive title
- A detailed description of the feature
- The motivation behind the feature
- Any alternative solutions or features you've considered
- Any additional context or screenshots

## 👀 Code Review Process

1. A maintainer will review your PR and provide feedback
2. You may be asked to make changes
3. Once approved, a maintainer will merge your PR
4. Your changes will be included in the next release

## 📝 License

By contributing, you agree that your contributions will be licensed under the project's [MIT License](LICENSE).

## 🙏 Thank You!

Your contributions make ZiroFit better for everyone. Thank you for taking the time to contribute!
