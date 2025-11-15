# Contributing to ZiroFit iOS

Thank you for your interest in contributing to ZiroFit! This document provides guidelines for contributing to the project.

## Getting Started

1. **Fork the repository**
   ```bash
   git clone https://github.com/yourusername/ziro-fit-ios.git
   cd ziro-fit-ios
   ```

2. **Set up your development environment**
   ```bash
   # Install dependencies
   bundle install
   
   # Run setup script
   ./scripts/setup.sh
   ```

3. **Create a feature branch**
   ```bash
   git checkout -b feature/your-feature-name
   ```

## Development Workflow

### Code Style

- We use SwiftLint to enforce code style
- Run `swiftlint` before committing
- Follow Swift naming conventions
- Use meaningful variable and function names

### Testing

- Write unit tests for all new features
- Ensure all tests pass before submitting a PR
- Run tests with: `bundle exec fastlane test`
- Aim for >80% code coverage

### Commit Messages

Follow conventional commit format:

```
type(scope): subject

body

footer
```

Types:
- `feat`: New feature
- `fix`: Bug fix
- `docs`: Documentation changes
- `style`: Code style changes (formatting, etc.)
- `refactor`: Code refactoring
- `test`: Test additions or modifications
- `chore`: Build process or auxiliary tool changes

Example:
```
feat(auth): implement biometric authentication

Added Touch ID and Face ID support for user authentication.
Includes fallback to password if biometric fails.

Closes #123
```

### Pull Request Process

1. **Update documentation** if needed
2. **Add tests** for new functionality
3. **Run the test suite** and ensure all tests pass
4. **Run SwiftLint** and fix any issues
5. **Update the CHANGELOG** if making significant changes
6. **Submit your PR** with a clear description

### Pull Request Checklist

- [ ] Code follows project style guidelines
- [ ] Self-review completed
- [ ] Comments added for complex code
- [ ] Documentation updated
- [ ] No new warnings introduced
- [ ] Tests added/updated and passing
- [ ] CHANGELOG updated (if applicable)

## Project Structure

```
ZiroFit/
├── ZiroFit/              # Main application
│   ├── Models/           # Data models
│   ├── Views/            # SwiftUI views
│   ├── ViewModels/       # ViewModels (MVVM)
│   ├── Services/         # Services (Auth, Sync, etc.)
│   ├── Utils/            # Utility functions
│   └── Config/           # Configuration files
├── ZiroFitTests/         # Unit tests
├── ZiroFitUITests/       # UI tests
└── fastlane/             # Fastlane configuration
```

## Code Review Process

1. All PRs require at least one approval
2. CI checks must pass
3. Code coverage should not decrease
4. Address all review comments
5. Keep PRs focused and reasonably sized

## Architecture Guidelines

### MVVM Pattern

- **Models**: Pure data structures
- **Views**: SwiftUI views, minimal logic
- **ViewModels**: Business logic, state management

### Offline-First

- Use WatermelonDB for local storage
- Implement optimistic UI updates
- Sync with backend when online
- Handle conflicts gracefully

### Best Practices

- Use async/await for asynchronous code
- Implement proper error handling
- Add haptic feedback for user interactions
- Support dark mode
- Follow accessibility guidelines
- Write self-documenting code

## Testing Guidelines

### Unit Tests

- Test business logic thoroughly
- Mock external dependencies
- Use descriptive test names
- Follow Arrange-Act-Assert pattern

### UI Tests

- Test critical user flows
- Keep tests independent
- Use accessibility identifiers
- Test on multiple devices/orientations

## Need Help?

- Check existing issues and PRs
- Ask questions in discussions
- Review the documentation
- Contact maintainers

## Code of Conduct

Please read and follow our [Code of Conduct](CODE_OF_CONDUCT.md).

## License

By contributing, you agree that your contributions will be licensed under the MIT License.
