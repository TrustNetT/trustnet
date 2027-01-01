# 🔐 App Signing Quick Start

**Goal**: Sign the app bundle for Google Play upload  
**Time**: 5-10 minutes  
**Status**: Files already configured ✅

---

## ⚡ TL;DR - Do This Now

### Step 1: Create Keystore (1 minute)

```bash
cd ~/GitProjects/TrustNet/trustnet-wip/android-app

keytool -genkey -v -keystore trustnetid.keystore \
  -keyalg RSA -keysize 2048 -validity 10000 -alias trustnetid
```

**When prompted, enter**:
```
Keystore password: trustnetid123
Confirm password: trustnetid123
First and Last Name: Your Name
Organizational Unit: Development
Organization: TrustNet
City or Locality: Your City
State or Province: Your State
Country Code: ES
Confirm info: yes
Key password: [press ENTER]
```

**Verify**:
```bash
ls -lh trustnetid.keystore
# Should show ~2-3 KB file
```

### Step 2: Build Signed Bundle (2-3 minutes)

```bash
cd ~/GitProjects/TrustNet/trustnet-wip/android-app

./gradlew clean bundleRelease
```

**Expected output**:
```
BUILD SUCCESSFUL in 20s
```

**Verify bundle**:
```bash
ls -lh app/build/outputs/bundle/release/app-release.aab
# Should show ~24-30 MB file
```

### Step 3: Upload to Google Play Console (5 minutes)

1. Go to: https://play.google.com/console
2. Click **TrustNetID** app
3. Go to: **Test and release** → **Internal testing**
4. Click **"Create new release"**
5. Click **"Upload"** and select: `app/build/outputs/bundle/release/app-release.aab`
6. Wait for upload (1-2 minutes)
7. **Verify**: Should show ✅ "Verified with target API 34" (NOT "not signed")

**Done!** ✅ Your app is signed and ready for testers.

---

## 📁 Files Already Configured For You

✅ **gradle.properties** - Contains signing credentials
```properties
TRUSTNET_STORE_FILE=trustnetid.keystore
TRUSTNET_STORE_PASSWORD=trustnetid123
TRUSTNET_KEY_ALIAS=trustnetid
TRUSTNET_KEY_PASSWORD=trustnetid123
```

✅ **app/build.gradle.kts** - Contains signing config
```kotlin
signingConfigs {
    create("release") {
        storeFile = file(...)
        storePassword = ...
        keyAlias = ...
        keyPassword = ...
    }
}
buildTypes {
    release {
        signingConfig = signingConfigs.getByName("release")
    }
}
```

✅ **.gitignore** - Protects keystore from git

---

## 🆘 Troubleshooting

### "keytool not found"
```bash
# Install Java (includes keytool)
sudo apt update && sudo apt install openjdk-21-jdk-headless
```

### "Bundle not signed" error in Play Console
1. Delete old keystore: `rm trustnetid.keystore`
2. Regenerate: Run Step 1 again
3. Rebuild: `./gradlew clean bundleRelease`
4. Reupload to Play Console

### "Keystore password incorrect"
1. Delete: `rm trustnetid.keystore`
2. Recreate using password: `trustnetid123`

---

## 📚 Full Documentation

For detailed explanation, see: [APP_SIGNING_GUIDE.md](APP_SIGNING_GUIDE.md)

Covers:
- Why signing is needed
- Keystore creation in detail
- Gradle configuration
- Google Play App Signing
- Backup & security
- Troubleshooting

---

## ✅ Checklist

- [ ] Run keytool command (Step 1)
- [ ] Verify trustnetid.keystore exists (~2-3 KB)
- [ ] Run `./gradlew clean bundleRelease` (Step 2)
- [ ] Verify app-release.aab exists (~24-30 MB)
- [ ] Upload to Google Play Console (Step 3)
- [ ] See ✅ "Verified with target API 34"
- [ ] Save keystore password securely

---

**Next**: Follow Steps 1-3 above, then proceed to [GOOGLE_PLAY_INTERNAL_TESTING_GUIDE.md](GOOGLE_PLAY_INTERNAL_TESTING_GUIDE.md)
