# TrustNetID - Google Play Store Publication Guide

**Target Date**: September 30, 2026 (TODAY - FINAL DEADLINE)  
**App Status**: MVP Complete ✅  
**Version**: 1.0.0

---

## 📋 Pre-Publication Checklist

### Step 1: Prepare Your Google Play Developer Account
**Time**: 5-10 minutes (or skip if already created)

- [ ] Go to https://play.google.com/console
- [ ] Sign in with your Google account
- [ ] Pay $25 one-time developer registration fee (if not already paid)
- [ ] Accept developer terms and conditions
- [ ] Complete business profile setup (company name, address, contact info)
- [ ] Verify your identity with Google

**Note**: If you already have a Play Developer Account, skip to Step 2.

---

## 🔐 Step 2: Create Keystore and Sign the APK

**Time**: 10 minutes  
**Location**: `~/GitProjects/TrustNet/trustnet-wip/android-app/`

**CRITICAL**: Google Play requires a signed APK. This keystore must be kept secure - you'll use it for all future updates.

### 2A: Create Keystore (One-time only)

```bash
cd ~/GitProjects/TrustNet/trustnet-wip/android-app

# Create keystore file
keytool -genkey -v -keystore trustnetid.keystore -keyalg RSA -keysize 2048 -validity 10000 -alias trustnetid

# You'll be prompted for:
# - Keystore Password: [CREATE STRONG PASSWORD - SAVE THIS!]
# - Key Password: [SAME AS ABOVE IS FINE]
# - First/Last Name: [Your Name]
# - Organization: TrustNet
# - City: [Your City]
# - State: [Your State]
# - Country Code: ES (Spain) or your country
# - Confirm: yes
```

**⚠️ IMPORTANT**: Save the keystore file location and passwords securely:
```
Keystore Path: ~/GitProjects/TrustNet/trustnet-wip/android-app/trustnetid.keystore
Password: [YOUR_KEYSTORE_PASSWORD]
Alias: trustnetid
```

### 2B: Create Signing Configuration in Android Studio (or Gradle)

**Option A: Using gradle.properties file (Recommended)**

Create/edit `~/GitProjects/TrustNet/trustnet-wip/android-app/gradle.properties`:

```properties
# Signing Configuration
TRUSTNET_STORE_FILE=trustnetid.keystore
TRUSTNET_STORE_PASSWORD=YOUR_KEYSTORE_PASSWORD
TRUSTNET_KEY_ALIAS=trustnetid
TRUSTNET_KEY_PASSWORD=YOUR_KEYSTORE_PASSWORD
```

**Option B: Using build.gradle (Less secure - avoid)**

---

## 📦 Step 3: Build Release APK or AAB

**Time**: 2-3 minutes  
**Location**: `~/GitProjects/TrustNet/trustnet-wip/android-app/`

Google Play prefers **App Bundle (.aab)** over APK because it's smaller and optimized for each device.

### Build App Bundle (Recommended)

```bash
cd ~/GitProjects/TrustNet/trustnet-wip/android-app

# Clean previous builds
./gradlew clean

# Build release bundle
./gradlew bundleRelease

# Output will be at:
# app/build/outputs/bundle/release/app-release.aab
```

### Alternative: Build Release APK

```bash
./gradlew assembleRelease

# Output will be at:
# app/build/outputs/apk/release/app-release.apk
```

**Verify Build Success**:
```bash
ls -lh app/build/outputs/bundle/release/app-release.aab
# Should show file size ~5-15MB
```

---

## 🎯 Step 4: Create App in Google Play Console

**Time**: 5 minutes  
**URL**: https://play.google.com/console

### 4A: Create New App

1. Click **"Create app"** button
2. **Default Language**: English
3. **App Name**: `TrustNetID`
4. **App or Game**: Select "App"
5. Click **"Create app"**

### 4B: Set Up App Information

Left menu → **App Information**:

- **App Name**: TrustNetID
- **Short Description**: "Verify your identity with passport OCR"
- **Full Description** (see template below):
  ```
  TrustNetID is a mobile identity verification app that uses optical 
  character recognition (OCR) to extract and validate passport data.
  
  Features:
  - Instant passport scanning with automatic MRZ detection
  - Secure SHA-256 token generation for identity verification
  - Simple, intuitive user interface
  - Real-time document alignment feedback
  - Version 1.0.0 MVP
  
  Privacy: This MVP version processes all data locally on your device. 
  No data is transmitted to external servers.
  ```

---

## 🖼️ Step 5: Add Store Listing Content

**Time**: 15-20 minutes  
**Left Menu** → **Store listing**

### 5A: Screenshots

**Requirement**: 2-8 screenshots of your app

Create 4 screenshots using your Android device (16:9 aspect ratio):

```bash
# Take screenshots on device:
adb shell screencap -p /sdcard/screenshot.png
adb pull /sdcard/screenshot.png ~/screenshot.png

# Take 4 key screens:
# 1. Welcome/Document Type Selection
# 2. Camera Capture (showing document in alignment frame)
# 3. Verification Screen (showing extracted names/data)
# 4. Success Screen (showing generated token)
```

**Upload to Play Console**:
- Go to Store listing → Screenshots
- Upload at least 2 phone screenshots
- Add captions:
  1. "Select document type"
  2. "Capture passport with camera"
  3. "Verify extracted information"
  4. "Generate identity token"

### 5B: Feature Graphic

**Requirement**: 1024×500 px banner image

Create using any image editor or use this simple text-based design:
- Purple background (#7C3AED)
- White text: "TrustNetID - Identity Verification"
- Save as `feature_graphic.png`

### 5C: App Icon

**Requirement**: 512×512 px icon

Your app icon from `app/src/main/res/mipmap/ic_launcher_round.png`

### 5D: Privacy Policy URL

**Requirement**: MANDATORY

Create a privacy policy document. Use template:

```markdown
# Privacy Policy - TrustNetID

## Data Collection
- This MVP version does NOT collect any personal data
- All document processing happens locally on your device
- No data is sent to external servers

## Storage
- Captured passport data is displayed temporarily during verification
- Token is generated locally and displayed to user
- No data is stored persistently

## Third-party Services
- This app does not use third-party analytics or tracking
- No ads or ad networks included

## Changes
- This policy may change in future versions

Last Updated: September 30, 2026
```

**Publish your privacy policy**:
- Option 1: Host on your website (e.g., `https://yourdomain.com/privacy`)
- Option 2: Use GitHub Pages (free)
- Option 3: Use Google Sites (free)

**Then**: Paste URL in Play Console → Store listing → Privacy policy

---

## 📝 Step 6: Content Rating Questionnaire

**Left Menu** → **Content rating**

Answer the questionnaire (takes 2-3 minutes):

- **Violence**: No
- **Sexual Content**: No
- **Substance Abuse**: No
- **Profanity**: No
- **Gambling**: No
- **Ads**: No
- **Parental Controls**: Not applicable

Click **"Save"** → Get your rating (usually PEGI 3 or similar)

---

## 💰 Step 7: Set Up Pricing and Distribution

**Left Menu** → **Pricing and distribution**

### Countries/Regions
- [ ] Uncheck "Auto-deliver to all countries"
- [ ] Check specific countries where you want to distribute
- [ ] Minimum: Check "Spain" (if based there), or select your target markets

### Pricing
- [ ] Select: **Free**
- [ ] All checkboxes under distribution options selected

---

## 📤 Step 8: Upload Your App

**Left Menu** → **Release** → **Production**

### Option A: Upload App Bundle (Recommended)

1. Click **"Create new release"**
2. Under "App bundles": Click **"Browse files"**
3. Select your: `app/build/outputs/bundle/release/app-release.aab`
4. Click **"Upload"** (wait 1-2 minutes for processing)

### Option B: Upload APK

1. Click **"Create new release"**
2. Under "APKs": Click **"Browse files"**
3. Select your: `app/build/outputs/apk/release/app-release.apk`
4. Click **"Upload"** (wait 1-2 minutes for processing)

**Verify Upload**:
- Should show: ✅ "Verified with target API 34"
- No errors (green checkmarks)

---

## ✅ Step 9: Review Release Details

After upload, you'll see:

```
Target API Level:     34 ✅
Min API Level:        23 ✅
Architecture Support: arm64-v8a, armeabi-v7a ✅
Version Name:         1.0.0
Version Code:         1
```

**Update Release Notes**:
- Click **"Release notes"** section
- Add: "Initial MVP release with OCR passport scanning and token generation"
- Language: English

---

## 🚀 Step 10: Submit for Review

**CRITICAL - FINAL STEP**:

1. Review all sections (green checkmarks for each):
   - ✅ App content (filled)
   - ✅ Pricing & distribution (set)
   - ✅ Content rating (questionnaire done)
   - ✅ Release (APK/AAB uploaded)

2. Click **"Review release"** (at bottom)

3. Read through final checklist:
   - ✅ App complies with Google Play policies
   - ✅ Content rating is appropriate
   - ✅ I'm authorized to submit this app

4. Click **"Start rollout to Production"**

5. Confirm: **"Release to production"**

---

## ⏱️ What Happens Next

### Google Play Review Timeline

```
Submission Time (Sep 30, 15:50)
            ↓
Google Automated Checks (1-2 hours)
            ↓
Manual Review by Google Team (24-72 hours typical)
            ↓
Decision: Approved or Rejected
            ↓
If Approved: Available on Play Store within minutes
If Rejected: Email with specific reasons, resubmit after fixes
```

### Check Review Status

- Go to **Release** → **Production**
- Status shows: "Pending review", "In review", "Approved", or "Rejected"
- Check your **Google Play Console email** for notifications

---

## 🛠️ Troubleshooting Common Issues

### Issue: "Release does not include all required files"
**Solution**: Make sure you uploaded .aab file, not .apk. If using APK, must upload separate APKs for different architectures.

### Issue: "App targeting API 34 requires Google Play services v13+ support"
**Solution**: Already configured in your build.gradle. Rebuild: `./gradlew clean assembleRelease`

### Issue: "Review rejected - contains unplayable content"
**Solution**: Likely because of NFC permission (left over from Phase 2). For MVP:
1. Remove NFC permission from AndroidManifest.xml
2. Rebuild and resubmit

```xml
<!-- REMOVE THIS for MVP:
<uses-permission android:name="android.permission.NFC" />
<uses-feature
    android:name="android.hardware.nfc"
    android:required="true" />
-->
```

### Issue: "App crashed or requires testing"
**Solution**: Make sure validation code is in place (which you just added). Test locally first with multiple captures.

---

## 📋 Post-Submission Checklist

After clicking **"Start rollout"**:

- [ ] Received "Release submitted" confirmation message
- [ ] Email confirmation from Google Play Console
- [ ] Saved release notes and version code (1) for future reference
- [ ] Backed up keystore file and passwords in secure location:
  ```
  ~/GitProjects/TrustNet/trustnet-wip/android-app/trustnetid.keystore
  Password: [SAVED SECURELY]
  ```

---

## 🎯 Key Dates & Deadlines

| Task | Date | Status |
|------|------|--------|
| MVP Development | Sep 1-30 | ✅ COMPLETE |
| Final Testing | Sep 30 (TODAY) | ✅ COMPLETE |
| Play Store Submission | Sep 30 (TODAY) | 🔄 READY |
| Google Review | Oct 1-3 | ⏳ PENDING |
| Public Launch | Oct 3-5 | 📅 ESTIMATED |

---

## 🚨 URGENT BEFORE SUBMITTING

**Check these NOW** before uploading to Play Store:

1. ✅ Remove debug logging that shows sensitive data
   ```bash
   grep -r "Log\\.d" app/src/main/java/com/trustnetid/app/*.kt | wc -l
   # (Should be < 50 lines - production level acceptable)
   ```

2. ✅ Verify token generation is working
   - Test capture → Confirm → Success screen with token

3. ✅ Remove NFC intent filters if keeping MVP OCR-only
   - Check: `app/src/main/AndroidManifest.xml`
   - NFC permission should be optional or removed

4. ✅ Check minSdk and targetSdk
   ```bash
   grep -E "minSdk|targetSdk" app/build.gradle
   # Should show: minSdk 23, targetSdk 34
   ```

5. ✅ Version code must be > 0
   ```bash
   grep "versionCode" app/build.gradle
   # Should show: versionCode 1
   ```

---

## 📞 Support & Resources

- **Google Play Console Help**: https://support.google.com/googleplay/android-developer
- **App Security & Privacy**: https://support.google.com/googleplay/android-developer/answer/10787469
- **Review Guidelines**: https://play.google.com/about/developer-content-policy/
- **API Level Requirements**: https://developer.android.com/guide/topics/manifest/uses-sdk-element

---

## 💾 Save This Configuration

After successful submission, save these values for future updates:

```
APP_ID: [From Google Play Console URL]
VERSION_NAME: 1.0.0
VERSION_CODE: 1
KEYSTORE_PATH: ~/GitProjects/TrustNet/trustnet-wip/android-app/trustnetid.keystore
PACKAGE_NAME: com.trustnetid.app
MIN_SDK: 23
TARGET_SDK: 34
```

---

**FINAL STATUS**: Ready for immediate submission ✅  
**ESTIMATED TIME TO LIVE**: Oct 1-5, 2026  
**NEXT STEPS**: Execute Steps 2-10 above to complete publication

