# TrustNetID - Complete App Signing Guide

**Date**: September 30, 2026  
**App**: TrustNetID v1.0.0 MVP  
**Package Name**: com.trustnetid.app  
**Status**: Ready for signing and Play Store submission

---

## 🔐 What is App Signing?

Google Play requires all apps to be **digitally signed** with a certificate. This proves:
- ✅ The app is from you (authenticity)
- ✅ The app hasn't been modified since signing (integrity)
- ✅ All future updates come from the same certificate

**Two-tier System**:
1. **Upload Key**: You create this to sign APK/AAB before uploading to Play Console
2. **App Signing Key**: Google Play creates this automatically (you don't need to do anything)

---

## 📋 SECTION 1: Prerequisites Checklist

Before starting, verify you have:

- [x] Android project at: `~/GitProjects/TrustNet/trustnet-wip/android-app/`
- [x] Java/Keytool installed: `keytool -version` (part of Java JDK)
- [x] build.gradle.kts configured with signing config ✅ (already done)
- [x] gradle.properties with signing credentials ✅ (already done)
- [x] Google Play Developer Account (created earlier)

**Verify keytool is available**:
```bash
keytool -version
# Should show: keytool 21 or similar
```

---

## 🔑 SECTION 2: Create Signing Keystore (One-Time Only)

### Step 2A: Navigate to App Directory

```bash
cd ~/GitProjects/TrustNet/trustnet-wip/android-app
```

### Step 2B: Generate Keystore File

Run this command:

```bash
keytool -genkey -v -keystore trustnetid.keystore \
  -keyalg RSA -keysize 2048 -validity 10000 \
  -alias trustnetid
```

**What each parameter means**:
- `-genkey`: Generate a new key
- `-v`: Verbose output (show progress)
- `-keystore trustnetid.keystore`: Output filename
- `-keyalg RSA`: Encryption algorithm (RSA is standard)
- `-keysize 2048`: Key strength (2048 bits is secure)
- `-validity 10000`: Valid for 10,000 days (~27 years)
- `-alias trustnetid`: Certificate name within keystore

### Step 2C: Enter Keystore Details

The command will prompt you for information. **Enter these values**:

```
Enter keystore password: trustnetid123
Re-enter new password: trustnetid123

What is your first and last name?
  [Unknown]:  Your Full Name

What is the name of your organizational unit?
  [Unknown]:  Development

What is the name of your organization?
  [Unknown]:  TrustNet

What is the name of your City or Locality?
  [Unknown]:  Your City

What is the name of your State or Province?
  [Unknown]:  Your State

What is the two-letter country code for this unit?
  [Unknown]:  ES

Is CN=Your Full Name, OU=Development, O=TrustNet, L=Your City, ST=Your State, C=ES correct?
  [no]:  yes

Enter key password for <trustnetid>
        (RETURN if same as keystore password): [Press ENTER]

Re-enter new password: [Press ENTER]
```

### Step 2D: Verify Keystore Created

```bash
ls -lh trustnetid.keystore
# Should show file size ~2-3 KB
```

**Success indicator**: File created at `~/GitProjects/TrustNet/trustnet-wip/android-app/trustnetid.keystore`

---

## ⚙️ SECTION 3: Configure Gradle for Signing

### Step 3A: Verify gradle.properties Configuration

Check file: `~/GitProjects/TrustNet/trustnet-wip/android-app/gradle.properties`

Should contain:
```properties
TRUSTNET_STORE_FILE=trustnetid.keystore
TRUSTNET_STORE_PASSWORD=trustnetid123
TRUSTNET_KEY_ALIAS=trustnetid
TRUSTNET_KEY_PASSWORD=trustnetid123
```

✅ **Status**: Already configured for you!

### Step 3B: Verify build.gradle.kts Configuration

Check file: `~/GitProjects/TrustNet/trustnet-wip/android-app/app/build.gradle.kts`

Should contain:
```kotlin
signingConfigs {
    create("release") {
        storeFile = file(project.findProperty("TRUSTNET_STORE_FILE") as String? ?: "trustnetid.keystore")
        storePassword = project.findProperty("TRUSTNET_STORE_PASSWORD") as String? ?: ""
        keyAlias = project.findProperty("TRUSTNET_KEY_ALIAS") as String? ?: "trustnetid"
        keyPassword = project.findProperty("TRUSTNET_KEY_PASSWORD") as String? ?: ""
    }
}

buildTypes {
    release {
        isMinifyEnabled = false
        signingConfig = signingConfigs.getByName("release")
    }
}
```

✅ **Status**: Already configured for you!

---

## 📦 SECTION 4: Build Signed Release Bundle

### Step 4A: Clean Build (Remove Old Artifacts)

```bash
cd ~/GitProjects/TrustNet/trustnet-wip/android-app
./gradlew clean
```

### Step 4B: Build Signed Release Bundle

```bash
./gradlew bundleRelease
```

**Expected output**:
```
BUILD SUCCESSFUL in 20s
```

### Step 4C: Verify Signed Bundle

The bundle will be created at:
```bash
ls -lh app/build/outputs/bundle/release/app-release.aab
```

**Success indicators**:
- ✅ File exists
- ✅ File size: 24-30 MB
- ✅ BUILD SUCCESSFUL message

### Step 4D: Verify Bundle is Signed

Use jarsigner to verify:

```bash
cd ~/GitProjects/TrustNet/trustnet-wip/android-app

# Verify signature
jarsigner -verify -verbose -certs app/build/outputs/bundle/release/app-release.aab

# Should show:
# - jar verified
# - Certificate fingerprint (40-character hex string)
```

---

## 🎯 SECTION 5: Upload to Google Play Console

### Step 5A: Prepare Upload

1. Make sure you have the signed bundle:
   ```bash
   ls ~/GitProjects/TrustNet/trustnet-wip/android-app/app/build/outputs/bundle/release/app-release.aab
   ```

2. Note this path for uploading

### Step 5B: Open Google Play Console

1. Go to: https://play.google.com/console
2. Sign in with your Google account
3. Click on **TrustNetID** app
4. Go to: **Test and release** → **Internal testing**

### Step 5C: Create New Release

1. Click **"Create new release"**
2. In **"Upload app bundles"** section, click **"Upload"** or drag-drop
3. Select: `app-release.aab`
4. Wait for upload to complete (1-2 minutes)

**Success indicators**:
- ✅ File uploaded successfully
- ✅ Shows "Verified with target API 34"
- ✅ All green checkmarks (✓)
- ✅ No error message: "All uploaded bundles must be signed"

---

## 🔗 SECTION 6: Google Play App Signing (Automatic)

### What is This?

After you upload your signed bundle, **Google Play automatically**:
1. Extracts your upload key certificate
2. Creates a new app signing key (managed by Google)
3. Uses the app signing key to sign the final APK delivered to users

**You don't need to do anything** — Google handles this automatically.

### Verify App Signing Status

1. In Google Play Console, go: **Setup** → **App signing**
2. Should show:
   - ✅ "Google Play is managing your app signing key"
   - ✅ Your upload certificate fingerprint (SHA-256 hash)
   - ✅ App signing certificate fingerprint (different from upload cert)

This means your app is properly set up for Play Store!

---

## 🛡️ SECTION 7: Keystore Security & Backup

### ⚠️ CRITICAL: Keep Keystore Safe

**Do NOT lose this file!** If you lose the keystore:
- You CANNOT update the app on Play Store
- You must create a new app with different package name
- All user installs break

### Backup Keystore

```bash
# Create secure backup
cp ~/GitProjects/TrustNet/trustnet-wip/android-app/trustnetid.keystore ~/trustnetid.keystore.backup

# Store backup in secure location:
# - Personal password manager (LastPass, 1Password, Bitwarden)
# - Encrypted external drive
# - Secure cloud storage (Google Drive, OneDrive with encryption)

# DO NOT commit to git (already in .gitignore)
```

### Store Keystore Password Securely

Record this information in secure location:

```
=== TrustNetID Keystore Information ===
App: TrustNetID
Package: com.trustnetid.app
Keystore File: trustnetid.keystore
Keystore Password: trustnetid123
Key Alias: trustnetid
Key Password: trustnetid123
Validity: 10,000 days (~27 years)
Created: September 30, 2026

Upload Certificate SHA-256: [Shown in Play Console after first upload]
```

---

## 📋 SECTION 8: Troubleshooting

### Issue: "jarsigner not found"

**Solution**: Jarsigner is part of Java. Verify Java is installed:
```bash
java -version
# Should show Java 21 or similar
```

If not found, install OpenJDK:
```bash
sudo apt update && sudo apt install openjdk-21-jdk-headless
```

### Issue: "Keystore password incorrect"

**Solution**: Regenerate keystore:
```bash
cd ~/GitProjects/TrustNet/trustnet-wip/android-app
rm trustnetid.keystore  # Delete old keystore
# Then repeat SECTION 2 above
```

### Issue: "Build fails with 'signing config not found'"

**Solution**: Verify gradle.properties has:
```bash
grep TRUSTNET_STORE_FILE gradle.properties
# Should show: TRUSTNET_STORE_FILE=trustnetid.keystore
```

If missing, add signing config (from SECTION 3).

### Issue: "BUILD SUCCESSFUL but uploaded bundle says 'not signed'"

**Solution**: 
1. Verify keystore file exists:
   ```bash
   ls trustnetid.keystore
   ```
2. Rebuild with clean:
   ```bash
   ./gradlew clean bundleRelease
   ```
3. Verify bundle is actually signed:
   ```bash
   jarsigner -verify app/build/outputs/bundle/release/app-release.aab
   ```

### Issue: "Certificate fingerprint doesn't match after rebuild"

**This is OK!** - Rebuilding doesn't change the certificate. The fingerprint stays the same as long as you use the same keystore file. If you accidentally deleted and regenerated the keystore, you'd need a new app listing.

---

## ✅ Complete Signing Checklist

### Pre-Signing
- [ ] Java/keytool available: `keytool -version` works
- [ ] Project directory: `~/GitProjects/TrustNet/trustnet-wip/android-app/`
- [ ] Google Play Developer Account created

### Keystore Creation
- [ ] Ran keytool command
- [ ] Entered all required information
- [ ] `trustnetid.keystore` file created (ls shows 2-3 KB)
- [ ] Keystore password saved securely: `trustnetid123`
- [ ] Key alias saved: `trustnetid`

### Gradle Configuration
- [ ] gradle.properties has signing config (4 TRUSTNET_* properties)
- [ ] build.gradle.kts has signingConfigs block
- [ ] build.gradle.kts sets signingConfig in release buildType

### Build & Verify
- [ ] Ran `./gradlew clean bundleRelease` successfully
- [ ] BUILD SUCCESSFUL message shown
- [ ] app-release.aab exists (24-30 MB)
- [ ] jarsigner -verify shows "jar verified"

### Play Console
- [ ] Opened Google Play Console
- [ ] Created/found TrustNetID app
- [ ] Created new release in Internal testing track
- [ ] Uploaded app-release.aab successfully
- [ ] No error: "All uploaded bundles must be signed" ✅
- [ ] Shows "Verified with target API 34" ✅

### Security
- [ ] Keystore file backed up securely
- [ ] Keystore password saved in password manager
- [ ] Keystore NOT committed to git (in .gitignore)
- [ ] Printed this checklist and filed it securely

---

## 🚀 Next Steps

After completing this guide:

1. **Verify signed bundle uploaded**: Go to Google Play Console → Internal testing → see your release
2. **Add release notes**: Describe what's new in v1.0.0
3. **Add testers**: Invite people to beta test
4. **Wait for processing**: Google verifies bundle (1-2 minutes)
5. **Share test link**: Give testers the Play Store link

---

## 📞 Quick Reference

| Task | Command |
|------|---------|
| Verify Java | `java -version` |
| Verify keytool | `keytool -version` |
| Generate keystore | `keytool -genkey -v -keystore trustnetid.keystore -keyalg RSA -keysize 2048 -validity 10000 -alias trustnetid` |
| Check keystore | `ls -lh trustnetid.keystore` |
| Clean build | `./gradlew clean` |
| Build signed bundle | `./gradlew bundleRelease` |
| Verify bundle signed | `jarsigner -verify app/build/outputs/bundle/release/app-release.aab` |
| Find built bundle | `ls -lh app/build/outputs/bundle/release/app-release.aab` |

---

## 🎯 Success Criteria

✅ **You know you're done when**:
1. `trustnetid.keystore` file exists in app directory
2. `./gradlew bundleRelease` builds successfully
3. `app-release.aab` uploaded to Google Play Console without "not signed" error
4. Play Console shows ✅ "Verified with target API 34"
5. You can see your app in internal testing track

---

**Status**: Ready to sign and upload! 🚀  
**Next**: Follow SECTION 4 to build the signed bundle, then upload to Google Play Console (SECTION 5)
