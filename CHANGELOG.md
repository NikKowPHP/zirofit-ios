# Changelog

All notable changes to the ZiroFit iOS app will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added
- Complete authentication system with Supabase integration
- Client management (create, read, update, delete)
- Workout session tracking with exercise logging
- Workout programs/templates view
- Calendar with bookings and planned sessions
- Offline-first architecture with WatermelonDB
- Automatic sync service with push/pull operations
- Push notification support with deep linking
- Background sync with BackgroundTasks framework
- Haptic feedback throughout the app
- Loading skeleton views for better UX
- Empty states for all list views
- SwiftUI animations and transitions
- Unit tests for core services and models
- UI tests for critical user flows
- CI/CD pipeline with GitHub Actions
- Comprehensive testing and deployment documentation

### Core Features
- User authentication (sign up, sign in, sign out, session restore)
- Dashboard with quick stats and recent activity
- Client list with search and filtering
- Client detail view with tabbed interface
- Add/edit client forms with validation
- Workout sessions with exercise logging
- Sets tracking (weight, reps, RPE)
- Rest timers during workouts
- Workout templates library
- Calendar view with UIKit integration
- Booking creation and management
- Profile view with sync status
- Manual sync option
- Sync indicator in UI

### Technical Improvements
- MVVM architecture implementation
- Offline-first data strategy
- Optimistic UI updates
- Reactive state management with Combine
- Network state monitoring
- Error handling and recovery
- Memory-efficient data loading
- Performance optimizations

### Developer Experience
- Fastlane integration for automation
- SwiftLint for code quality
- SwiftFormat for consistent style
- Pull request template
- Contributing guidelines
- Code of conduct
- Comprehensive README
- Testing guide
- Deployment guide

## [1.0.0] - TBD

### Initial Release
- First public release to App Store
- Complete feature set for personal trainers
- Offline support
- Real-time sync
- Push notifications

---

## Version History

### Pre-release Versions

#### v0.9.0 - Beta 3
- Complete UI implementation
- All core features functional
- Bug fixes from beta testing

#### v0.8.0 - Beta 2
- Sync service improvements
- Performance optimizations
- UI polish

#### v0.7.0 - Beta 1
- Initial TestFlight release
- Core features implemented
- Basic testing completed

#### v0.1.0 - Alpha
- Project structure setup
- Basic architecture
- Initial models and services
