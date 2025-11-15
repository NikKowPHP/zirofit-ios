# Deployment Guide

Complete guide for deploying ZiroFit iOS to TestFlight and the App Store.

## Prerequisites

- Apple Developer Program membership ($99/year)
- App Store Connect access
- Xcode 14.0 or later
- Valid provisioning profiles and certificates
- App Store Connect API Key (for automation)

## Initial Setup

### 1. Apple Developer Account Setup

1. **Enroll in Apple Developer Program**
   - Visit https://developer.apple.com/programs/
   - Complete enrollment ($99/year)

2. **Create App ID**
   - Go to Certificates, Identifiers & Profiles
   - Create new App ID: `com.zirofit.app`
   - Enable capabilities:
     - Push Notifications
     - Background Modes
     - Sign in with Apple (if needed)

3. **Create Certificates**
   ```bash
   # Using Fastlane Match (recommended)
   bundle exec fastlane match development
   bundle exec fastlane match appstore
   ```

### 2. App Store Connect Setup

1. **Create App Record**
   - Login to App Store Connect
   - Go to "My Apps" > "+" > "New App"
   - Fill in:
     - Platform: iOS
     - Name: ZiroFit
     - Primary Language: English
     - Bundle ID: com.zirofit.app
     - SKU: zirofit-ios

2. **Set Up App Information**
   - App Information > Category: Health & Fitness
   - Subtitle: Personal Training Management
   - Keywords: fitness, training, workout, gym, personal trainer
   - Support URL: https://zirofit.com/support
   - Marketing URL: https://zirofit.com
   - Privacy Policy URL: https://zirofit.com/privacy

3. **Age Rating**
   - Complete age rating questionnaire
   - Recommended: 4+ (no sensitive content)

### 3. Configure Fastlane

1. **Initialize Fastlane**
   ```bash
   cd /path/to/ziro-fit-ios
   bundle exec fastlane init
   ```

2. **Create App Store Connect API Key**
   - Go to App Store Connect > Users and Access > Keys
   - Create new API key with "App Manager" role
   - Download the .p8 file
   - Save to `fastlane/AppStore_ApiKey.json`:
   ```json
   {
     "key_id": "YOUR_KEY_ID",
     "issuer_id": "YOUR_ISSUER_ID",
     "key": "-----BEGIN PRIVATE KEY-----\n...\n-----END PRIVATE KEY-----"
   }
   ```

3. **Store Secrets**
   ```bash
   # For CI/CD, add to GitHub Secrets:
   # - APP_STORE_CONNECT_API_KEY
   # - MATCH_PASSWORD
   # - FASTLANE_USER
   # - FASTLANE_PASSWORD
   ```

## Deploying to TestFlight

### Automated Deployment (Recommended)

1. **Tag a Release**
   ```bash
   git tag -a v1.0.0 -m "Release version 1.0.0"
   git push origin v1.0.0
   ```

2. **GitHub Actions Automatic Deploy**
   - Push triggers `.github/workflows/testflight.yml`
   - Builds, tests, and uploads to TestFlight
   - Monitor progress in Actions tab

### Manual Deployment

1. **Run Tests**
   ```bash
   bundle exec fastlane test
   ```

2. **Deploy to TestFlight**
   ```bash
   bundle exec fastlane beta
   ```

3. **Monitor Upload**
   - Check Fastlane output for success
   - Verify build appears in App Store Connect
   - Build processes in 10-15 minutes

### TestFlight Configuration

1. **Internal Testing**
   - Add internal testers in App Store Connect
   - Internal builds are available immediately
   - Test with 5-10 internal users first

2. **External Testing**
   - Submit build for external testing
   - Add test information:
     - What to test
     - Known issues
     - How to provide feedback
   - Wait for App Store review (24-48 hours)
   - Invite external testers

3. **Feedback Collection**
   - Monitor TestFlight feedback
   - Check crash reports
   - Review app analytics

## Beta Testing Checklist

- [ ] Internal testing completed (1 week)
- [ ] All critical bugs fixed
- [ ] External testing completed (2 weeks)
- [ ] User feedback reviewed and addressed
- [ ] Performance metrics acceptable
- [ ] Crash rate < 1%
- [ ] All features work as expected
- [ ] Documentation updated
- [ ] Release notes prepared

## Deploying to App Store

### Pre-Submission Checklist

- [ ] App tested on multiple devices
- [ ] All App Store Connect metadata complete
- [ ] Screenshots prepared (all required sizes)
- [ ] App preview videos (optional but recommended)
- [ ] Privacy policy published
- [ ] Support URL active
- [ ] Terms of service (if required)
- [ ] Export compliance documentation
- [ ] Content rights verified
- [ ] Age rating verified

### Required Screenshots

Prepare screenshots for:
- 6.7" Display (iPhone 15 Pro Max): 1290 x 2796 pixels
- 6.5" Display (iPhone 14 Plus): 1284 x 2778 pixels
- 5.5" Display (iPhone 8 Plus): 1242 x 2208 pixels
- 12.9" iPad Pro: 2048 x 2732 pixels

Use Fastlane to generate:
```bash
bundle exec fastlane screenshots
```

### Submit for Review

1. **Via Fastlane**
   ```bash
   bundle exec fastlane release version:1.0.0
   ```

2. **Manual Submission**
   - Go to App Store Connect
   - Select your app version
   - Complete all required fields
   - Select build from TestFlight
   - Submit for review

### App Store Metadata

**App Name**: ZiroFit

**Subtitle**: Personal Training Management

**Description**:
```
ZiroFit is the complete personal training management solution for fitness professionals and their clients. 

KEY FEATURES:
• Client Management - Track all your clients in one place
• Workout Planning - Create and assign custom workout programs
• Progress Tracking - Monitor client progress with measurements and photos
• Calendar Integration - Schedule sessions and bookings
• Offline Support - Work anywhere, sync when online
• Real-time Sync - Changes sync automatically across devices

PERFECT FOR:
• Personal trainers
• Gym owners
• Fitness coaches
• Athletic trainers

Download ZiroFit today and take your training business to the next level!
```

**Keywords**:
fitness, workout, training, gym, personal trainer, exercise, health, wellness, client management, workout planner

**Support URL**: https://zirofit.com/support

**Marketing URL**: https://zirofit.com

### App Review Information

**Contact Information**:
- First Name: [Your Name]
- Last Name: [Your Last Name]
- Phone Number: [Your Phone]
- Email: support@zirofit.com

**Demo Account** (if required):
- Username: demo@zirofit.com
- Password: [Provide demo password]
- Notes: Demo account with sample data

**Notes for Reviewer**:
```
ZiroFit is a personal training management app that helps fitness professionals manage their clients, workouts, and schedules.

KEY TESTING STEPS:
1. Sign in with demo account
2. View client list
3. Create a workout session
4. Add exercises to session
5. Complete workout
6. Check calendar view

The app requires a Supabase backend for full functionality. All features work offline and sync when online.
```

## Post-Submission

### Review Timeline

- Initial review: 24-48 hours
- Additional reviews (if rejected): 24 hours each
- Total time to approval: 2-5 days typically

### If Rejected

1. Read rejection reason carefully
2. Address all issues mentioned
3. Update app if needed
4. Respond to App Review team if clarification needed
5. Resubmit

### After Approval

1. **Release Options**:
   - **Manual Release**: Control when app goes live
   - **Automatic Release**: Live immediately after approval
   - **Scheduled Release**: Set specific date/time

2. **Monitor Launch**:
   - Watch for crash reports
   - Monitor App Store reviews
   - Check analytics
   - Respond to user reviews

3. **Post-Launch**:
   - Announce release on social media
   - Update website
   - Send email to TestFlight testers
   - Monitor support channels

## Ongoing Maintenance

### Regular Updates

- Bug fixes: As needed
- Minor updates: Monthly
- Major updates: Quarterly

### Update Process

1. Increment version number
2. Update CHANGELOG
3. Test thoroughly
4. Deploy to TestFlight
5. Beta test (1-2 weeks)
6. Submit to App Store
7. Release

### Version Numbering

Follow Semantic Versioning:
- **Major**: Breaking changes (2.0.0)
- **Minor**: New features (1.1.0)
- **Patch**: Bug fixes (1.0.1)

## Troubleshooting

### Build Upload Fails

```bash
# Check for code signing issues
bundle exec fastlane match development --readonly
bundle exec fastlane match appstore --readonly

# Verify certificates
security find-identity -v -p codesigning
```

### App Review Rejection

Common reasons and solutions:

1. **Guideline 2.1 - Performance**: App crashes
   - Fix crashes
   - Test thoroughly
   - Provide crash logs

2. **Guideline 4.0 - Design**: Poor UI/UX
   - Review Human Interface Guidelines
   - Improve design
   - Test on multiple devices

3. **Guideline 5.1.1 - Data Collection**: Privacy issues
   - Update privacy policy
   - Add privacy manifest
   - Clarify data usage

## Support

For deployment issues:
- Apple Developer Support: https://developer.apple.com/support/
- Fastlane Docs: https://docs.fastlane.tools
- GitHub Issues: Create an issue in the repository

