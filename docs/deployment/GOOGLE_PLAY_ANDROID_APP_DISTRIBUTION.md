# Google Play Android App Distribution Guide

**Last Updated**: July 21, 2026  
**Project**: TrustNet  
**Package**: com.trustnet.app  
**Scope**: Complete guide from developer account setup through production release

---

## Table of Contents

1. [Google Play Developer Account Setup](#google-play-developer-account-setup)
2. [APK Build & Signing](#apk-build--signing)
3. [Internal Testing (Beta Release)](#internal-testing-beta-release)
4. [App Store Listing](#app-store-listing)
5. [Production Release](#production-release)
6. [Post-Launch Management](#post-launch-management)

---

## Google Play Developer Account Setup

### Prerequisites
- Google account (Gmail)
- Valid payment method (credit/debit card)
- Developer account registration fee (one-time: ~$25 USD)
- Registered business entity or individual name

### Step 1: Create Google Play Developer Account

1. Go to [Google Play Console](https://play.google.com/console)
2. Click **"Create account"**
3. Accept terms and conditions
4. Complete developer profile:
   - **Account name**: TrustNet (or your organization name)
   - **Email**: Use primary project email
   - **Country/Region**: Select your location
   - **Accept terms**: Agree to all policies and agreements
5. Pay registration fee ($25 USD)

**Note**: Payment verification may take 24-48 hours

### Step 2: Configure Developer Profile

After account creation:

1. Go to **Account settings** (gear icon)
2. Configure **General settings**:
   - Developer name: TrustNet
   - Email address (for notifications)
   - Phone number (for account recovery)
3. Configure **App signing**:
   - Accept Google Play's app signing (recommended)
   - Generate or upload signing key
4. Add **Payment profile**:
   - Business details (if applicable)
   - Tax information (if required by region)

### Step 3: Verify Email & Phone

1. Check email for verification link
2. Verify phone number via SMS
3. Keep backup phone number on file

**Status**: Account is now ready for app submissions

---

## APK Build & Signing

### Build Environment Setup

**Prerequisites**:
- Android Studio 2024.1+
- Java 21 (as configured in gradle.properties)
- Gradle 8.6
- Android SDK API 34 (or higher)

**File Locations**:
```
~/GitProjects/TrustNet/android-app/
├── app/build.gradle.kts
├── gradle.properties
├── local.properties
└── gradle/wrapper/gradle-wrapper.properties
```

### Step 1: Configure Build Settings

Verify `gradle.properties`:
```properties
org.gradle.java.home=/usr/lib/jvm/java-21-openjdk-amd64
android.useAndroidX=true
android.enableJetifier=false
```

Verify `app/build.gradle.kts`:
```kotlin
android {
    compileSdk = 34
    defaultConfig {
        minSdk = 23
        targetSdk = 34
        versionCode = 1
        versionName = "1.0.0"
    }
}
```

### Step 2: Generate Signing Key

**First time only**: Create a keystore file for signing your APK

```bash
cd ~/GitProjects/TrustNet/android-app

# Generate keystore (interactive - follow prompts)
keytool -genkey -v -keystore trustnet-release-key.keystore \
  -keyalg RSA -keysize 2048 -validity 10000 \
  -alias trustnet-release-key

# You will be prompted for:
# - Keystore password (create a strong password - SAVE THIS!)
# - Key password (usually same as keystore password)
# - Your name/organization
# - Location (city)
# - State/Province
# - Country code (e.g., US)
```

**Output**: `trustnet-release-key.keystore` file created

**CRITICAL**: 
- Store keystore file in **SECURE location** (NOT in git)
- Keep password in **secure password manager**
- Backup keystore file to secure location
- **You cannot recover this file if lost**

### Step 3: Configure Signing in Build

Add to `app/build.gradle.kts`:

```kotlin
signingConfigs {
    release {
        storeFile = file("../trustnet-release-key.keystore")
        storePassword = System.getenv("TRUSTNET_KEYSTORE_PASSWORD") ?: ""
        keyAlias = "trustnet-release-key"
        keyPassword = System.getenv("TRUSTNET_KEY_PASSWORD") ?: ""
    }
}

buildTypes {
    release {
        signingConfig = signingConfigs.release
        minifyEnabled = true
        shrinkResources = true
        proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"))
    }
}
```

### Step 4: Build Release APK

```bash
cd ~/GitProjects/TrustNet/android-app

# Set environment variables (required for signing)
export TRUSTNET_KEYSTORE_PASSWORD="your-keystore-password"
export TRUSTNET_KEY_PASSWORD="your-key-password"

# Build release APK
./gradlew assembleRelease

# Output: app/build/outputs/apk/release/app-release.apk
```

**Verification**:
```bash
# Verify APK is signed correctly
jarsigner -verify -verbose app/build/outputs/apk/release/app-release.apk

# Check APK size
ls -lh app/build/outputs/apk/release/app-release.apk
```

### Step 5: Generate App Bundle (AAB)

Google Play prefers App Bundles over APKs (smaller download):

```bash
./gradlew bundleRelease

# Output: app/build/outputs/bundle/release/app-release.aab
```

**AAB vs APK**:
- **AAB (App Bundle)**: Google Play generates optimized APK per device (~5-8 MB)
- **APK**: Single file for all devices (~12-15 MB)
- **Recommendation**: Use AAB for production

---

## Internal Testing (Beta Release)

### Purpose
Test with real users on actual devices before production release

### Step 1: Create Closed Testing Track

1. Go to [Google Play Console](https://play.google.com/console)
2. Select your app (create new app if needed)
3. Navigate to **Testing** → **Internal testing**
4. Click **Create new release**
5. Upload APK/AAB:
   - Click **Browse files**
   - Select `app-release.aab` (or `app-release.apk`)
   - Review package name: `com.trustnet.app`
   - Verify app version: `1.0.0`
6. Add release notes:
   ```
   **Internal Testing Build**
   - PACE authentication framework
   - NFC government ID reading
   - Results display screen
   - Java 21 compatibility
   
   Testing Focus:
   - NFC device detection on various Android versions
   - PACE authentication flow
   - Error handling
   ```

### Step 2: Add Testers

1. In **Internal testing** track, scroll to **Testers**
2. Click **Add testers**
3. Create or select existing Google Group:
   - Option A: Use existing email list
   - Option B: Create Google Group (recommended)
     ```
     Group Name: trustnet-internal-testers
     Email: trustnet-internal-testers@googlegroups.com
     ```
4. Add tester email addresses (can start with just yourself)

### Step 3: Distribute to Testers

1. Click **Create release** on the build
2. Set testing availability:
   - Select countries (start with your country)
   - Set testing period (e.g., 7 days, or unlimited)
3. Review release details
4. Click **Start rollout to internal testing**

**Result**: 
- Testers receive Google Play link
- Can download and install on real devices
- Can provide feedback in Play Console

### Step 4: Monitor Testing Feedback

1. Go to **Testing** → **Internal testing**
2. Monitor **Tester feedback**:
   - User reviews
   - Crash reports
   - Device-specific issues
3. Track **Crashes and ANRs**:
   - Real-time crash monitoring
   - Stack traces
   - Affected devices
4. Build fixes as needed:
   - Repeat build & release cycle for each fix
   - Version code increases by 1 each build

### Step 5: Migrate to Closed Testing (Optional)

Once internal testing is successful:

1. Go to **Testing** → **Closed testing (Beta)**
2. Create similar release process
3. Expand tester pool (100+ users)
4. Run for 1-2 weeks
5. Monitor metrics:
   - Crash rate (target: < 0.5%)
   - ANR rate (target: < 0.1%)
   - User reviews (target: 4+ stars)

---

## App Store Listing

### Create App Store Entry

1. Go to [Google Play Console](https://play.google.com/console)
2. Click **All apps** → **Create app**
3. App name: `TrustNet`
4. Set default language: English
5. Select category: **Tools** (or appropriate category)
6. Click **Create app**

### Complete App Details

#### Basic Information
- **App name**: TrustNet
- **Short description** (80 characters):
  ```
  Verify identity with NFC-enabled government ID via secure PACE authentication
  ```
- **Full description** (4000 characters max):
  ```
  TrustNet securely reads and verifies government-issued identification documents 
  via NFC (Near Field Communication) technology. Uses standardized PACE 
  (Password Authenticated Connection Establishment) authentication for secure data access.
  
  **Features:**
  - NFC government ID scanning
  - PACE authentication framework
  - Secure data verification
  - Results display with protected field indication
  
  **Requirements:**
  - Android 6.0+ (API 23+)
  - NFC-enabled device
  - Government-issued ID with NFC chip
  
  **Privacy:**
  - Data is processed locally on your device
  - No data sent to external servers
  - Full privacy control
  ```

#### Screenshots (5 required, up to 8 max)
1. App icon/splash screen
2. Scan screen
3. Results screen
4. Feature highlight 1
5. Feature highlight 2

Screenshots must be:
- **Dimensions**: 1080x1920 pixels (9:16 aspect ratio)
- **Format**: PNG or JPG
- **Size**: < 1 MB each

#### App Icon
- **Dimensions**: 512x512 pixels
- **Format**: PNG (32-bit with alpha)
- **Safe area**: 442x442 pixels (outer 70 pixels for rounded corners)

#### Feature Graphic
- **Dimensions**: 1024x500 pixels
- **Format**: PNG or JPG

#### Video (Optional)
- YouTube preview video URL (2-3 minutes)

### Content Rating

1. Navigate to **App content** → **Content rating**
2. Complete questionnaire:
   - Violence, nudity, sexual content (N/A for utility app)
   - Financial transactions (N/A)
   - Third-party services (None)
3. Submit → Get rating (usually instant)

### Privacy Policy

1. Navigate to **App content** → **Privacy policy**
2. Enter privacy policy URL:
   ```
   https://trustnet.example.com/privacy-policy
   ```
   (Or provide policy text if no website)

**Must cover**:
- Data collection practices
- NFC data handling
- User privacy rights
- Data retention
- Third-party services

### Target Audience

1. Navigate to **Target audience**
2. Select appropriate rating:
   - **Everyone** (12+): Suitable for general audience
   - **Mature 17+**: If sensitive data handling
3. Select target age group (e.g., 18+)

---

## Production Release

### Pre-Release Checklist

Before submitting to production:

- [ ] Internal testing completed successfully
- [ ] Crash rate < 0.5%
- [ ] All critical bugs fixed
- [ ] App store listing complete
- [ ] Privacy policy in place
- [ ] Content rating assigned
- [ ] Screenshots and assets uploaded
- [ ] Version code incremented
- [ ] Version name updated
- [ ] Build is signed with production key

### Step 1: Create Production Release

1. Go to **Release** → **Production**
2. Click **Create new release**
3. Upload final AAB/APK:
   - `app/build/outputs/bundle/release/app-release.aab`
   - Verify package name: `com.trustnet.app`
   - Verify version: `1.0.0` (versionCode: 1)
4. Add release notes:
   ```
   **TrustNet v1.0.0 - Initial Release**
   
   Features:
   - Secure NFC government ID reading
   - PACE authentication for protected files
   - Real-time results display
   - Support for ICAO 9303 passports and IDs
   
   Supported devices:
   - Android 6.0+
   - NFC-enabled devices
   ```

### Step 2: Review App Content

1. Navigate to **App content**
2. Verify all sections complete:
   - Content rating ✓
   - Privacy policy ✓
   - Screenshots and assets ✓
   - Target audience ✓
3. Confirm no policy violations

### Step 3: Set Rollout Strategy

**Initial Release Options**:

**Option A: Phased Rollout** (Recommended)
```
- Day 1: 5% of target audience
- Day 3: 10% (if no critical issues)
- Day 5: 25% (if no issues)
- Day 7: 50%
- Day 10: 100%
```

**Option B: Staged Rollout**
```
- Start: 10% of users
- Monitor for 24 hours
- Increase to 50% if stable
- Final: 100%
```

**Option C: Full Release**
- Immediate 100% release (not recommended for first release)

**How to set rollout**:
1. Click **Manage rollout** on your release
2. Set percentage: `5` (for 5%)
3. Click **Update rollout**
4. Monitor for issues over 24-48 hours
5. Increase percentage when stable

### Step 4: Submit for Review

1. Review all information one final time
2. Click **Submit for review**
3. Google Play team reviews:
   - Automated scanning (2-4 hours)
   - Manual review (24-48 hours typically)
4. Possible outcomes:
   - **Approved**: App appears on Play Store
   - **Rejected**: Review rejection reason and resubmit
   - **Pending**: Under review (check status regularly)

### Step 5: Launch

Once approved:
1. Click **Start rollout**
2. App appears in Google Play Store
3. Users can find and download via search
4. Rollout percentage increases on your schedule

---

## Post-Launch Management

### Day 1-7: Monitoring

1. Go to **Analytics** → **Overview**
2. Monitor key metrics:
   - **Installs**: Track download volume
   - **Crashes**: Monitor stability (target: < 0.5%)
   - **ANRs**: App Not Responding rate (target: < 0.1%)
   - **Uninstalls**: If spiking, investigate issues
3. Check **Android vitals**:
   - Crash rate
   - ANR rate
   - Battery drain
   - Startup time

### Responding to Issues

**If crash rate > 1%**:
1. Check crash details in **Crashes and ANRs**
2. Identify pattern (device, OS version, feature)
3. Prepare hotfix
4. Build new APK with incremented versionCode
5. Submit as new release (rollout to 5% first)

**If users report issue**:
1. Check **User reviews** in **Rating and reviews**
2. Respond to negative reviews
3. Explain fix (if available)
4. Ask for re-rating after update

### Regular Updates

**Update Cycle**: Every 2-4 weeks
1. Prepare new release (features/fixes)
2. Update version name (e.g., 1.0.1)
3. Increment version code
4. Build and test
5. Submit phased rollout (start at 25%)
6. Increase to 100% if stable

### Metrics to Track

| Metric | Target | Frequency |
|--------|--------|-----------|
| Crash rate | < 0.5% | Daily |
| ANR rate | < 0.1% | Daily |
| Startup time | < 5 seconds | Weekly |
| Rating | 4.0+ stars | Weekly |
| Retention (7-day) | > 30% | Weekly |
| Uninstall rate | < 5% | Monthly |

### User Feedback Loop

1. **Read reviews** daily
2. **Respond to reviews** professionally
3. **Track common complaints** in spreadsheet
4. **Prioritize fixes** based on frequency
5. **Communicate updates** to users

---

## Troubleshooting

### Common Issues

**Issue**: "App not signed correctly"
- **Solution**: Verify keystore file exists, password correct, signing config proper
- **Check**: `jarsigner -verify -verbose app-release.apk`

**Issue**: "Package name mismatch"
- **Solution**: Ensure `build.gradle.kts` has `applicationId = "com.trustnet.app"`
- **Check**: `aapt dump badging app-release.apk | grep package`

**Issue**: "Crash on startup"
- **Solution**: Check logcat for NullPointerException or missing resources
- **Check**: `adb logcat | grep AndroidRuntime`

**Issue**: "NFC not detected after release"
- **Solution**: Verify AndroidManifest.xml has NFC permissions and intent filters
- **Check**: `aapt dump permissions app-release.apk`

**Issue**: "High crash rate after release"
- **Solution**: Pause rollout immediately, investigate crash logs, prepare hotfix
- **Steps**:
  1. Go to Play Console
  2. Click **Manage rollout**
  3. Set percentage to 0% (pauses rollout)
  4. Fix issue
  5. Build new version
  6. Resubmit with new versionCode

---

## Security Best Practices

### Keystore Management

- **Location**: Store `trustnet-release-key.keystore` in secure location (NOT git)
- **Backup**: Create encrypted backup on external drive
- **Password**: Use 16+ character password in secure password manager
- **Expiration**: Validity set to 10000 days (~27 years) - renew before expiration

### API Keys & Credentials

- **NEVER commit**: API keys, Google Play API credentials
- **Store in**: Password manager or encrypted environment variables
- **Environment setup**:
  ```bash
  export TRUSTNET_KEYSTORE_PASSWORD="your-password"
  export TRUSTNET_KEY_PASSWORD="your-password"
  ```

### Code Obfuscation

Enable ProGuard/R8 in release builds:
```kotlin
buildTypes {
    release {
        minifyEnabled = true
        shrinkResources = true
        proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"))
    }
}
```

---

## Contact & Support

For questions or issues:
- **Google Play Support**: [support.google.com/googleplay](https://support.google.com/googleplay)
- **Android Developer Docs**: [developer.android.com](https://developer.android.com)
- **Project Docs**: See `~/wip/priv/trustnet-wip/docs/` for TrustNet-specific information

---

**Document Version**: 1.0.0  
**Last Updated**: July 21, 2026  
**Status**: Ready for use
