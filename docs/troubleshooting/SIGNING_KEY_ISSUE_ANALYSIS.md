# App Signing Key Mismatch - Technical Analysis

**Date**: December 2026  
**Status**: 🔴 CRITICAL BLOCKER - Google Play Release  
**Issue**: App bundle rejected due to signing key mismatch

---

## Problem Summary

When uploading the app bundle (v1.0.0, build 3) to Google Play Console, received error:

```
App Bundle is signed with the wrong key.
This app's expected signing key has the SHA1 fingerprint:
  41:D5:99:CB:CE:02:EC:70:E7:98:EF:44:DA:A6:9C:58:DD:CC:93:AA
```

---

## Key Fingerprints Involved

| Key Type | SHA1 Fingerprint | Status |
|----------|------------------|--------|
| **Google Play App Signing Key** | `41:D5:99:CB:CE:02:EC:70:E7:98:EF:44:DA:A6:9C:58:DD:CC:93:AA` | Expected by Google (they control this) |
| **Previous Upload Key** | `CB:3F:23:48:A9:1C:81:63:50:48:81:8C:94:C8:51:3D:E3:A9:B9` | Used for previous release that worked |
| **Current Local Keystore** (root) | `C8:3F:23:48:A5:1C:B1:63:50:48:81:36:C4:94:CB:51:3D:E3:A9:B9` | Located at: `~/wip/priv/trustnet-wip/trustnetid.keystore` |
| **Android-app Keystore** | `4B:64:8E:B2:57:B1:E7:4B:6A:C9:87:17:50:D7:11:D0:09:3E:D6:27` | Located at: `~/wip/priv/trustnet-wip/android-app/trustnetid.keystore` |

---

## Why This Happens

### Android App Signing Two-Tier System

1. **Upload Key** (Developer creates locally)
   - You sign the APK/AAB with this key before uploading
   - Proves authenticity during upload
   - Must stay consistent across all releases for the same app

2. **App Signing Key** (Google Play creates automatically)
   - Google Play creates this when you first upload an app
   - Used for signing final APKs delivered to users
   - You never see or control this key

### The Problem

Once an app is registered in Google Play:
- ✅ All future uploads must use the SAME Upload Key that was used initially
- ❌ Changing the Upload Key = rejection by Google Play
- ❌ We somehow switched from the original Upload Key to a different one

---

## Root Cause

**The build.gradle.kts signing configuration**:
```kotlin
storeFile = file("${project.rootDir}/../trustnetid.keystore")
```

This points to: `~/wip/priv/trustnet-wip/trustnetid.keystore`

**Current state**:
- This keystore exists but has SHA1 `C8:3F:23:48:...`
- The previous working release used SHA1 `CB:3F:23:48:...`
- **Conclusion**: The keystore was replaced or regenerated at some point

---

## Solutions

### Solution A: Locate Original Upload Key (If Available)
**If you have a backup or know where the original keystore is:**
1. Restore the original keystore to: `~/wip/priv/trustnet-wip/trustnetid.keystore`
2. Verify it produces SHA1: `CB:3F:23:48:A9:1C:81:63:50:48:81:8C:94:C8:51:3D:E3:A9:B9`
3. Rebuild app bundle: `cd ~/wip/priv/trustnet-wip/android-app && ./gradlew bundleRelease`
4. Re-upload to Google Play Console

### Solution B: Delete and Start Fresh (Recommended for Testing)
**Since this is still in testing phase (not live):**
1. **Delete the app from Google Play Console** (Admin dashboard)
   - This resets the app's signing key registry
   - Only possible before going live
2. **Create new app entry** for v1.0.0 build 3
3. **Upload bundle** with current keystore (any key works for first upload)
4. Google Play creates new App Signing Key automatically
5. All future releases use current keystore

### Solution C: Contact Google Play Support
If app is already live and you lost the original Upload Key:
- Google Play may be able to re-register the Upload Key
- Requires proving ownership of the app
- Can take several days

---

## Verification Commands

### Check current keystore SHA1:
```bash
keytool -list -v -keystore ~/wip/priv/trustnet-wip/trustnetid.keystore \
  -storepass trustnetid123 | grep "SHA1"
```

### Rebuild app bundle (if keystore is corrected):
```bash
cd ~/wip/priv/trustnet-wip/android-app
./gradlew bundleRelease
```

### View generated bundle SHA1:
```bash
jarsigner -verify -verbose \
  ~/wip/priv/trustnet-wip/android-app/app/build/outputs/bundle/release/app-release.aab
```

---

## Next Steps

**AWAITING USER DECISION**:
1. **Do you have the original keystore file from the previous release?**
   - If YES → Use Solution A (restore original keystore)
   - If NO → Proceed to step 2

2. **Can we delete and re-register the app on Google Play (testing scenario)?**
   - If YES → Use Solution B (delete & start fresh)
   - If NO → Contact Google Play Support (Solution C)

---

**Time to Resolution**: Depends on your choice above
- Solution A: 10 minutes (if you have the keystore)
- Solution B: 30 minutes (delete, re-register, re-upload)
- Solution C: 3-5 days (Google Play support)

