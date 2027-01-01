# TrustNetID Google Play Upload: Troubleshooting & Root Cause Scenarios

**Date:** November 4, 2026  
**Purpose:** Decision tree and troubleshooting guide for Google Play upload failures

---

## 🔴 SCENARIO 1: Upload Rejected with SHA1 Signing Key Mismatch

### Symptoms

```
Bundle Signature Error
The app bundle was signed with a different upload key than 
the one registered for this app.

Expected SHA1: CB:3F:23:48:A9:1C:81:63:50:48:81:8C:94:C8:51:3D:E3:A9:B9
Received SHA1: C8:3F:23:48:A5:1C:B1:63:50:48:81:36:C4:94:CB:51:3D:E3:A9:B9
```

### Root Cause

The app was registered on Google Play with a DIFFERENT keystore than the one you're using now.

**This means:**
- Either the original keystore was never backed up
- Or you're using a different keystore than the first upload
- Or the keystore was recreated/regenerated
- Or multiple developer accounts registered different keystores

### Decision Tree

```
QUESTION 1: Do you have a backup of the original keystore?
├─ YES → Go to "Solution: Use Original Keystore"
└─ NO  → Continue to QUESTION 2

QUESTION 2: Was this app ever uploaded to Google Play before?
├─ YES → Go to "Solution: Contact Google Play Support"
└─ NO  → Go to "Solution: Re-register the App" (only for test builds)

QUESTION 3: Can you check the app's upload history?
├─ YES (upload history visible) → Google Play Support likely can help
├─ NO (no history visible) → App may need to be deleted and re-registered
└─ UNKNOWN → Contact Google Play Support with both SHA1s
```

### Solution 1: Use Original Keystore

**Steps:**
1. Locate backup of original keystore (external drive, password manager, etc.)
2. Copy it to: `~/wip/priv/trustnet-wip/trustnetid.keystore`
3. Update `android-app/gradle.properties` with the original keystore password
4. Test locally: `cd android-app && ./gradlew bundleRelease`
5. Upload: Follow standard upload process in "HOW TO BUILD A SIGNED RELEASE BUNDLE"

**Time estimate:** 10 minutes

### Solution 2: Contact Google Play Support

**Why this works:**
- Google Play Support can verify the app registration
- They can temporarily allow a different upload key
- Or they can tell you what the original key was

**Steps:**
1. Go to Google Play Developer Console → Help → Contact Support
2. Subject: "Signing key mismatch for TrustNetID app"
3. Message:
   ```
   App: TrustNetID
   Issue: Bundle upload rejected due to signing key mismatch
   
   Expected SHA1 (registered): CB:3F:23:48:A9:1C:81:63:50:48:81:8C:94:C8:51:3D:E3:A9:B9
   Our current keystore SHA1: C8:3F:23:48:A5:1C:B1:63:50:48:81:36:C4:94:CB:51:3D:E3:A9:B9
   
   Questions:
   1. Which upload key is registered for this app?
   2. Can we upload with our current keystore SHA1?
   3. Where can we find the original keystore if it's different?
   ```
4. Wait for response (typically 3-5 business days)
5. Follow their instructions

**Time estimate:** 3-5 days response time + 10 minutes action

### Solution 3: Re-register the App (⚠️ Only for Test Builds)

**⚠️ WARNING: Only do this if:**
- App is ONLY in internal testing (not production)
- You have NO users or release history
- You're willing to lose all test data

**⚠️ DO NOT do this if:**
- App is in beta or production
- App has users or download history
- You plan to publish to production

**Steps:**
1. Go to Google Play Developer Console
2. Settings → General → Delete app
3. Re-create app in Google Play Console
4. Set up new app entry
5. Upload with your current keystore
6. Start fresh testing

**Time estimate:** 30 minutes

**Consequences:**
- All test data lost
- Release history wiped
- Users can't see or update app (if was public)
- Only acceptable for very early stage apps

---

## 🔴 SCENARIO 2: Build Fails with "Keystore password was incorrect"

### Symptoms

```
BUILD FAILED
Keystore password was incorrect
```

### Root Cause

The password in `gradle.properties` doesn't match the actual keystore password.

### Diagnosis Steps

**Step 1: Test keystore with correct password**

```bash
keytool -list -v -keystore trustnetid.keystore -storepass trustnetid123
```

**If it works:** You see certificate details (password is correct)

**If it fails with "keystore password was incorrect":** The keystore was created with a different password

### Solution

**If password is `trustnetid123` (CORRECT):**
1. Verify `gradle.properties` has: `TRUSTNET_STORE_PASSWORD=trustnetid123`
2. Double-check for typos (no spaces, exact case)
3. Clean gradle cache: `./gradlew clean`
4. Rebuild: `./gradlew bundleRelease`

**If password is NOT `trustnetid123` (INCORRECT):**
1. Test all possible passwords:
   ```bash
   keytool -list -v -keystore trustnetid.keystore -storepass TrustNetID025
   keytool -list -v -keystore trustnetid.keystore -storepass trustnetid
   ```
2. When one works, update `gradle.properties` with the correct password
3. DO NOT change the keystore itself—just use the correct password
4. Rebuild: `./gradlew bundleRelease`

**Time estimate:** 5-10 minutes

---

## 🔴 SCENARIO 3: Build Fails with "Keystore file not found"

### Symptoms

```
BUILD FAILED
Keystore file trustnetid.keystore not found at [path]
```

### Root Cause

File doesn't exist at the location `gradle.properties` expects.

### Solution

**Step 1: Verify keystore location**

```bash
# From android-app directory
ls -la ../trustnetid.keystore
```

**Should show:** `trustnetid.keystore` in the `trustnet-wip` root directory

**Step 2: If file is missing**

1. Check backups for the keystore file
2. Copy it to: `~/wip/priv/trustnet-wip/trustnetid.keystore`
3. Verify with: `ls -la ../trustnetid.keystore`

**Step 3: If file path is wrong in gradle.properties**

1. Open: `android-app/gradle.properties`
2. Verify line: `TRUSTNET_STORE_FILE=trustnetid.keystore`
3. Path is relative to `android-app/` directory
4. Should point up one level to `trustnet-wip/` root

**Time estimate:** 5 minutes

---

## 🔴 SCENARIO 4: Upload Succeeds but App Not Appearing on Testers' Devices

### Symptoms

- Build uploaded successfully ✅
- Google Play Console shows "Release approved" ✅
- But testers don't receive the app or see update notification ❌

### Root Cause

Most likely cause is the app hasn't been rolled out to testers or testing configuration is wrong.

### Diagnosis Steps

1. Go to Google Play Console → Testing → Internal testing
2. Check: Do you see a "Manage testers" section?
3. Are the test email addresses listed?
4. Has release been manually sent to them?

### Solution

**Step 1: Add testers**
1. Go to Internal testing → Manage testers
2. Add email addresses of test users
3. Copy the opt-in link provided
4. Send link to testers

**Step 2: Ensure testers accept**
1. Testers must click the opt-in link
2. Testers must have the Google Play app installed
3. Testers must update from Play Store (not manually install)

**Step 3: Wait for rollout**
1. Google Play may take 1-2 hours to push the app
2. Users can force update by:
   - Opening Play Store app
   - Searching for "TrustNetID"
   - Clicking "Update"

**Time estimate:** 2-24 hours (includes propagation time)

---

## 🔴 SCENARIO 5: Multiple Conflicting Documentation Files

### Symptoms

- `APP_SIGNING_GUIDE.md` says password is `trustnetid123`
- `KEYSTORE_AND_SIGNING_RECORD.md` says password is `TrustNetID025`
- Confusion about which is correct
- Builds fail or succeed inconsistently

### Root Cause

Two documents created at different times with different information.

### Solution: This is Now Documented Permanently

**Single Source of Truth:**
- `docs/technical/ANDROID_APP_SIGNING_AND_GOOGLE_PLAY.md` ← USE THIS ONE

**What to do with old files:**
1. `APP_SIGNING_GUIDE.md` - Add note: "See ANDROID_APP_SIGNING_AND_GOOGLE_PLAY.md for current procedures"
2. `KEYSTORE_AND_SIGNING_RECORD.md` - CORRECT the password field from `TrustNetID025` to `trustnetid123`
3. Add date updated and reference to the new guide

**Going forward:**
- ONLY update ANDROID_APP_SIGNING_AND_GOOGLE_PLAY.md
- Other docs should reference it for authoritative values

**Time estimate:** 5 minutes

---

## ✅ VERIFICATION CHECKLIST

After any troubleshooting, verify you're back to working state:

- [ ] Keystore file exists and is readable: `ls -la trustnetid.keystore`
- [ ] Keystore password works: `keytool -list -v -keystore trustnetid.keystore -storepass trustnetid123` (succeeds without error)
- [ ] gradle.properties has correct values:
  - [ ] `TRUSTNET_STORE_FILE=trustnetid.keystore`
  - [ ] `TRUSTNET_STORE_PASSWORD=trustnetid123`
  - [ ] `TRUSTNET_KEY_ALIAS=trustnetid`
  - [ ] `TRUSTNET_KEY_PASSWORD=trustnetid123`
- [ ] Clean build succeeds: `cd android-app && ./gradlew clean bundleRelease` (no errors)
- [ ] Output file generated: `ls -lh app/build/outputs/bundle/release/app-release.aab` (file exists, ~24 MB)

If all checks pass ✅, the build is ready for upload.

---

## 📞 Quick Reference: Which Solution for Which Problem

| Problem | Solution | Time |
|---------|----------|------|
| SHA1 mismatch on Google Play upload | Scenario 1 (Find original keystore or contact support) | 5 min - 5 days |
| "Keystore password was incorrect" | Scenario 2 (Test passwords, update gradle.properties) | 5-10 min |
| "Keystore file not found" | Scenario 3 (Locate and copy keystore) | 5 min |
| App not reaching testers | Scenario 4 (Add testers, wait for rollout) | 2-24 hours |
| Confusing documentation | Scenario 5 (Use ANDROID_APP_SIGNING_AND_GOOGLE_PLAY.md) | 5 min |

---

**Last Updated:** November 4, 2026
