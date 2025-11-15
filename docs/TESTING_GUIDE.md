# Testing Guide

This guide covers how to test the ZiroFit iOS app comprehensively.

## Prerequisites

- Xcode 14.0 or later
- iOS Simulator or physical iOS device
- Network Link Conditioner (for network testing)
- Test Supabase account or backend instance

## Unit Testing

### Running Unit Tests

```bash
# Run all unit tests
bundle exec fastlane test

# Run specific test suite
xcodebuild test -scheme ZiroFit -destination 'platform=iOS Simulator,name=iPhone 15' -only-testing:ZiroFitTests/AuthServiceTests

# Generate code coverage
bundle exec fastlane test
open fastlane/test_output/index.html
```

### Test Categories

1. **Service Tests** - Authentication, Sync, Push Notifications
2. **Model Tests** - Data models and relationships
3. **ViewModel Tests** - Business logic and state management

## UI Testing

### Running UI Tests

```bash
# Run all UI tests
xcodebuild test -scheme ZiroFit -destination 'platform=iOS Simulator,name=iPhone 15' -only-testing:ZiroFitUITests

# Run specific UI test
xcodebuild test -scheme ZiroFit -destination 'platform=iOS Simulator,name=iPhone 15' -only-testing:ZiroFitUITests/AuthFlowUITests
```

### Manual UI Testing Checklist

- [ ] Test on multiple devices (iPhone SE, iPhone 15, iPhone 15 Pro Max, iPad)
- [ ] Test in both light and dark mode
- [ ] Test with different text sizes (accessibility)
- [ ] Test VoiceOver support
- [ ] Test landscape and portrait orientations

## Network Testing with Network Link Conditioner

### Setup

1. **Enable Network Link Conditioner**
   - Open System Preferences > Developer
   - Enable "Network Link Conditioner"
   - Or download from: https://developer.apple.com/download/all/

2. **Install on iOS Simulator**
   - Settings > Developer > Network Link Conditioner

### Test Scenarios

#### Test 1: SyncService Under Various Network Conditions

**Objective**: Verify sync behavior with different network conditions

**Steps**:
1. Configure Network Link Conditioner profiles:
   - **100% Loss**: No network
   - **3G**: Slow, moderate packet loss
   - **LTE**: Fast connection
   - **Very Bad Network**: High latency, packet loss

2. **Offline Mode Test**
   ```
   - Enable "100% Loss" profile
   - Launch app and login (should use cached credentials)
   - Create a new client
   - Verify client appears in local list
   - Add workout session for client
   - Verify all changes are stored locally
   - Disable Network Link Conditioner
   - Verify automatic sync triggers
   - Confirm changes appear on backend
   ```

3. **Slow Network Test**
   ```
   - Enable "3G" profile
   - Trigger manual sync
   - Verify sync indicator shows "Syncing"
   - Monitor sync completion time
   - Verify no crashes or timeouts
   ```

4. **Network Interruption Test**
   ```
   - Start a sync operation
   - Mid-sync, enable "100% Loss"
   - Verify graceful error handling
   - Re-enable network
   - Verify automatic retry
   ```

5. **Rapid Network Changes**
   ```
   - Toggle network on/off rapidly
   - Verify app handles state changes gracefully
   - Verify no data loss
   - Verify sync resumes when stable
   ```

**Expected Results**:
- App should handle all network conditions gracefully
- No crashes or data loss
- Sync should retry automatically when network returns
- User should see appropriate loading/error states

#### Test 2: Authentication Flow

**Steps**:
1. Clear app data
2. Launch app
3. Test sign-up with valid credentials
4. Sign out
5. Test sign-in with saved credentials
6. Test offline sign-in (with cached session)
7. Test session expiration handling

#### Test 3: Workout Session Flow

**Objective**: Test complete workout session creation and sync

**Steps**:
1. **Start New Workout (Online)**
   ```
   - Navigate to Workouts tab
   - Create new workout session
   - Select client
   - Choose workout template
   - Verify session created locally
   - Verify sync triggered
   ```

2. **Add Exercises (Offline)**
   ```
   - Enable "100% Loss"
   - Add exercise to session
   - Add sets with weight, reps, RPE
   - Verify data stored locally
   - Complete set with rest timer
   ```

3. **Complete Session (Returning Online)**
   ```
   - Disable Network Link Conditioner
   - Mark workout as complete
   - Verify sync triggered
   - Verify session appears on backend
   ```

## Database Schema Verification

### Comparing with Backend Prisma Schema

1. **Get Backend Schema**
   ```bash
   # From backend repository
   cat prisma/schema.prisma
   ```

2. **Review iOS Schema**
   ```bash
   # Check local schema
   open ZiroFit/Models/Database/Database.swift
   ```

3. **Verification Checklist**
   - [ ] All table names match (snake_case)
   - [ ] All column names match (snake_case)
   - [ ] Data types are compatible (String → text, Int → integer, Double → real)
   - [ ] Foreign keys are properly defined
   - [ ] Indexes match for performance
   - [ ] Default values match
   - [ ] Nullable fields match (`isOptional`)

4. **Common Mismatches to Check**
   ```
   Backend (Prisma)         iOS (WatermelonDB)
   ----------------         ------------------
   String                   .string
   Int                      .number
   DateTime                 .number (timestamp)
   Boolean                  .boolean
   userId (camelCase)       user_id (snake_case)
   ```

## Performance Testing

### Metrics to Monitor

1. **App Launch Time**
   - Target: < 2 seconds

2. **Sync Performance**
   - First sync: < 10 seconds for 100 records
   - Incremental sync: < 2 seconds

3. **Database Query Performance**
   - List view loads: < 500ms
   - Detail view loads: < 200ms

4. **Memory Usage**
   - Normal operation: < 100MB
   - After extended use: No memory leaks

### Tools

- Instruments > Time Profiler
- Instruments > Allocations
- Instruments > Network
- Xcode Memory Graph Debugger

## Accessibility Testing

1. **Enable VoiceOver**
   - Settings > Accessibility > VoiceOver

2. **Test Navigation**
   - All screens navigable with VoiceOver
   - All buttons have accessible labels
   - All images have accessibility descriptions
   - Form fields have proper hints

3. **Dynamic Type**
   - Settings > Accessibility > Display & Text Size
   - Test with largest text size
   - Verify no layout breaks

## Regression Testing

Before each release, verify:

- [ ] Authentication flow (sign up, sign in, sign out)
- [ ] Client management (create, edit, delete, list)
- [ ] Workout sessions (create, add exercises, complete)
- [ ] Calendar and bookings
- [ ] Sync functionality
- [ ] Push notifications
- [ ] Offline functionality
- [ ] Background sync

## Reporting Issues

When reporting bugs, include:

1. **Device info**: Model, iOS version
2. **Steps to reproduce**
3. **Expected vs actual behavior**
4. **Screenshots/videos**
5. **Console logs** if applicable
6. **Network conditions** if relevant

## Continuous Testing

```bash
# Run tests on every commit
git config core.hooksPath .githooks

# Pre-commit hook runs:
# - SwiftLint
# - SwiftFormat check
# - Unit tests (fast subset)
```

