# TrustNetID Android App Signing & Google Play Distribution

**Date Created:** November 4, 2026  
**Last Updated:** November 4, 2026  
**Purpose:** Complete guide to Android app signing, keystore management, and Google Play uploads. Prevents signing key mismatches and documentation errors.

**Status:** ⚠️ CRITICAL - Follow exactly to avoid upload rejections

---

## 🔴 CRITICAL ERROR HISTORY

### November 2, 2026: Google Play Signing Key Mismatch

**Problem:**
- App bundle rejected by Google Play Console
- Expected SHA1: `CB:3F:23:48:A9:1C:81:63:50:48:81:8C:94:C8:51:3D:E3:A9:B9`
- Received SHA1: `C8:3F:23:48:A5:1C:B1:63:50:48:81:36:C4:94:CB:51:3D:E3:A9:B9`

**Root Cause:**
1. Two documentation files created 11 minutes apart with conflicting passwords:
   - `APP_SIGNING_GUIDE.md` (17:10:54): Password `trustnetid123` ✅
   - `KEYSTORE_AND_SIGNING_RECORD.md` (17:21:33): Password `TrustNetID025` ❌
2. Keystore was committed to git (bad security practice)
3. No clear documentation on which password was correct
4. No documentation on where original keystore backup was stored

**How It Manifested:**
- Confusion about which credentials to use
- No clear single source of truth
- Risk of using wrong keystore for builds

**Resolution:**
- Verified keystore was created with password `trustnetid123`
- Extracted and tested keystore certificate details
- Confirmed SHA1 fingerprint: `C8:3F:23:48:A5:1C:B1:63:50:48:81:36:C4:94:CB:51:3D:E3:A9:B9`
- Issue is NOT with our keystore—it's a Google Play registration mismatch

**Prevention:** This document provides the single authoritative source for all signing details.

---

## 📋 SINGLE SOURCE OF TRUTH: KEYSTORE CREDENTIALS

**⚠️ USE THESE VALUES EXACTLY - DO NOT CREATE NEW KEYSTORES**

| Property | Value | Usage |
|----------|-------|-------|
| **Keystore File** | `trustnetid.keystore` | Build signing |
| **Location** | `~/wip/priv/trustnet-wip/trustnetid.keystore` | Gradle references `../trustnetid.keystore` from android-app/ |
| **Keystore Password** | `trustnetid123` | To unlock keystore (NEVER use `TrustNetID025` - that's wrong) |
| **Key Alias** | `trustnetid` | Cert name within keystore |
| **Key Password** | `trustnetid123` | Same as keystore password |
| **Algorithm** | RSA 2048-bit | Security encryption |
| **Signature** | SHA384withRSA | Signing method |
| **Validity** | 10,000 days (until Nov 2, 2053) | Certificate expiration |
| **Owner** | CN=TrustNetID, O=TrustNetID, L=Spain, ST=Spain, C=ES | Certificate identity |
| **SHA1 Fingerprint** | `C8:3F:23:48:A5:1C:B1:63:50:48:81:36:C4:94:CB:51:3D:E3:A9:B9` | Upload key fingerprint (local) |
| **Google Play Expected** | `CB:3F:23:48:A9:1C:81:63:50:48:81:8C:94:C8:51:3D:E3:A9:B9` | Different from ours - app registered with different key |

**⚠️ IMPORTANT NOTES:**
- Password `TrustNetID025` is INCORRECT and will cause build failures
- DO NOT create new keystores—this will change the SHA1 and break Google Play updates
- If this keystore is lost, the app CANNOT be updated on Google Play
- The keystore was created on Nov 2, 2026 at 12:39:20 UTC

---

## 🔧 BUILD CONFIGURATION: gradle.properties

**File Location:** `~/wip/priv/trustnet-wip/android-app/gradle.properties`

**Current Configuration (CORRECT):**
```properties
# Keystore file location (relative to app root)
TRUSTNET_STORE_FILE=trustnetid.keystore

# Keystore password - MUST match actual keystore password
TRUSTNET_STORE_PASSWORD=trustnetid123

# Key alias (certificate name within keystore)
TRUSTNET_KEY_ALIAS=trustnetid

# Key password (same as keystore password)
TRUSTNET_KEY_PASSWORD=trustnetid123
```

**⚠️ IF YOU CHANGE THESE VALUES:**
- Update them ONLY if the keystore itself is changed
- All passwords must match the actual keystore credentials
- If build fails with "keystore password incorrect", double-check these values match reality
- Test locally before committing: `cd android-app && ./gradlew bundleRelease`

---

## 🔐 SECURITY BEST PRACTICES

### DO NOT Commit Keystore to Git (Current Violation)

**Status:** ⚠️ The keystore IS currently committed (bad practice)

**Why it's a problem:**
- Keystores are sensitive security files
- Anyone with repo access can access the private key
- If repo is ever public, app signing key is compromised
- Private keys should NEVER be in version control

**What SHOULD have been done:**
1. Add `*.keystore` to `.gitignore`
2. Store keystore in secure backup (encrypted drive, password manager, Jenkins secrets)
3. Document the backup location clearly
4. Never commit keystore to ANY git repository

**Current Status:** Committed in commit `bef2fb1` (Nov 2, 12:40:57 UTC)

**Future Action:** Should be removed from git history (complex rebase operation - requires user decision)

### Do NOT Store Passwords in gradle.properties (Current Violation)

**Status:** ⚠️ Passwords are currently in gradle.properties (bad practice)

**Why it's a problem:**
- gradle.properties is sometimes committed to git
- Passwords in files can be accidentally exposed
- Different build environments need different credentials

**What SHOULD have been done:**
1. Store passwords in environment variables
2. Store in Jenkins secrets or GitHub Actions secrets
3. Store in `~/.gradle/gradle.properties` (user-level, not repo-level)
4. Read from environment at build time

**Current Status:** Passwords hardcoded in `android-app/gradle.properties`

**Example (Not Yet Implemented):**
```gradle
// In app/build.gradle.kts
signingConfigs {
    create("release") {
        storeFile = file(project.findProperty("TRUSTNET_STORE_FILE") as String? ?: "trustnetid.keystore")
        storePassword = System.getenv("TRUSTNET_STORE_PASSWORD") ?: project.findProperty("TRUSTNET_STORE_PASSWORD") as String?
        keyAlias = System.getenv("TRUSTNET_KEY_ALIAS") ?: project.findProperty("TRUSTNET_KEY_ALIAS") as String?
        keyPassword = System.getenv("TRUSTNET_KEY_PASSWORD") ?: project.findProperty("TRUSTNET_KEY_PASSWORD") as String?
    }
}
```

---

## 📝 CONFLICTING DOCUMENTATION (ISSUE & RESOLUTION)

### Problem: Two Documents with Different Passwords

**Document 1: APP_SIGNING_GUIDE.md**
- Created: September 30, 2026 at 17:10:54 UTC
- Password specified: `trustnetid123`
- Status: ✅ CORRECT

**Document 2: KEYSTORE_AND_SIGNING_RECORD.md**
- Created: September 30, 2026 at 17:21:33 UTC (11 minutes later)
- Password specified: `TrustNetID025`
- Status: ❌ INCORRECT/OUTDATED

**What Happened:**
1. APP_SIGNING_GUIDE was created first with correct password
2. Keystore was created and used with password `trustnetid123`
3. KEYSTORE_AND_SIGNING_RECORD was created to document the keystore
4. BUT it documented a DIFFERENT password than what was actually used
5. This created confusion for anyone reading the docs

### Solution: This Document is the Source of Truth

**Going forward:**
- THIS FILE (`ANDROID_APP_SIGNING_AND_GOOGLE_PLAY.md`) is the authoritative source
- Delete or update the conflicting documents
- Any future changes to keystore credentials MUST be updated here first
- Always test changes locally before committing

### Files That Need Cleanup

| File | Issue | Action |
|------|-------|--------|
| `KEYSTORE_AND_SIGNING_RECORD.md` | Password documented as `TrustNetID025` (WRONG) | ⚠️ Update or delete |
| `APP_SIGNING_GUIDE.md` | Correct but superseded by this document | ⚠️ Update to reference this file |
| `android-app/gradle.properties` | Passwords hardcoded (bad practice) | ⚠️ Future: move to environment vars |
| `trustnetid.keystore` | Committed to git (security issue) | ⚠️ Future: remove from history |

---

## 🏗️ HOW TO BUILD A SIGNED RELEASE BUNDLE

### Prerequisites
- Java/Keytool installed: `keytool -version`
- Gradle installed: `gradle --version`
- Correct keystore in place: `ls -la trustnetid.keystore`
- Correct passwords in gradle.properties

### Build Command

```bash
cd ~/wip/priv/trustnet-wip/android-app

# Clean build (recommended first time)
./gradlew clean bundleRelease

# Or rebuild without cleaning
./gradlew bundleRelease
```

### Expected Output

```
BUILD SUCCESSFUL in 15s
```

**Output file location:**
```
app/build/outputs/bundle/release/app-release.aab
```

**File size:** ~24 MB

### Verify Build Success

```bash
# Check output file exists
ls -lh app/build/outputs/bundle/release/app-release.aab

# Should show: 24 MB (approximately)
```

### Troubleshooting Build Failures

| Error | Cause | Solution |
|-------|-------|----------|
| `BUILD FAILED - Keystore file not found` | Path incorrect in gradle.properties | Verify `TRUSTNET_STORE_FILE=trustnetid.keystore` points to correct location |
| `Keystore password was incorrect` | Wrong password in gradle.properties | Verify `TRUSTNET_STORE_PASSWORD=trustnetid123` (NOT `TrustNetID025`) |
| `alias trustnetid does not exist` | Wrong key alias | Verify `TRUSTNET_KEY_ALIAS=trustnetid` |
| `BUILD FAILED - error: incompatible types` | Code compilation error | Check for Java/Kotlin syntax errors in source |

---

## 📤 GOOGLE PLAY UPLOAD PROCESS

### Step 1: Prepare the Bundle

```bash
cd ~/wip/priv/trustnet-wip/android-app
./gradlew clean bundleRelease
```

### Step 2: Open Google Play Console

URL: https://play.google.com/console

**Navigate to:** TrustNetID app → Test and release → Internal testing

### Step 3: Create Release

Click "Create new release" button

### Step 4: Upload Bundle

1. Click "Upload" or "Select bundle" button
2. Select: `app/build/outputs/bundle/release/app-release.aab`
3. Wait for upload to complete (1-2 minutes)

### Step 5: Verify Upload

Google Play should show:
```
✅ Verified with target API 34
```

**If you see an error about signing key mismatch:**
- SHA1 fingerprint in error message won't match our keystore
- This means the app was registered with a different signing key
- DO NOT create a new keystore
- Contact Google Play Support or check app registration
- See "Google Play Signing Key Mismatch" section below

### Step 6: Fill in Release Details

- Release notes for testers
- Test instructions
- Any compliance information needed

### Step 7: Review and Publish

- Review all information
- Click "Send to review" or "Publish" (for internal testing)

---

## 🔴 IF: Google Play Signing Key Mismatch Occurs

### Symptoms

Upload fails with error message:
```
Bundle Signature Error: The app bundle was signed with a different upload key than the one registered for this app.
```

Google Play shows:
- Expected SHA1: (different from our keystore)
- Upload key SHA1: `C8:3F:23:48:A5:1C:B1:63:50:48:81:36:C4:94:CB:51:3D:E3:A9:B9`

### ⚠️ DO NOT: Create a New Keystore

**This will break the app!**

Once an app is published with a signing key, ALL future updates MUST use the SAME key. Creating a new keystore means:
- Can never update the app on Google Play
- Users can never receive new versions
- App becomes unmaintainable

### What to Do Instead

**Option 1: Find the Original Keystore**
1. Check personal machine backups
2. Check external drives or secure storage
3. Check previous developer machines
4. Look for encrypted backups of keystore file
5. If found, use it instead of current keystore

**Option 2: Contact Google Play Support**
1. Go to Google Play Developer Console
2. Click "Help" → "Contact Support"
3. Explain: "Signing key mismatch - need to verify registered app key"
4. Provide both SHA1 fingerprints
5. Ask if they can manually update the registration or provide the original key fingerprint
6. Response time: typically 3-5 business days

**Option 3: Re-register the App** (Only for Internal Testing)
1. Delete app from Google Play Console (only works for internal testing)
2. Re-register with current keystore
3. Lost all previous test data and release history
4. NOT recommended for production apps

### Prevention for Future

- KEEP the keystore secure and backed up
- Never lose access to it
- Document where backups are stored
- Test uploads before publicizing app

---

## 📊 REFERENCE: Google Play Two-Tier Signing System

### What Google Play Requires

Android app signing is a TWO-TIER system:

```
┌─────────────────────────────────────────────────────┐
│ Your Local Keystore (Upload Key)                    │
│ - You manage and control                            │
│ - Used to sign APK/AAB before upload               │
│ - Must NEVER change after first upload             │
│ - SHA1: C8:3F:23:48:A5:1C:B1:63:50:48:81:36:C4:94:CB:51:3D:E3:A9:B9
└─────────────────────────────────────────────────────┘
                         ↓
                  Upload to Google Play
                         ↓
┌─────────────────────────────────────────────────────┐
│ Google Play's App Signing Key (Auto-Generated)      │
│ - Google Play manages and controls                  │
│ - Signs final APK sent to users                    │
│ - You never see or control this                    │
│ - Created automatically on first upload            │
└─────────────────────────────────────────────────────┘
```

**Key Rule:** The upload key MUST always be the same. If SHA1 doesn't match what Google Play has on file, upload is rejected.

### Why Verification Failed

- App was registered with one upload key (different SHA1)
- We're trying to upload with different key
- Google Play rejects it for security reasons
- This prevents anyone else from impersonating the app

---

## ✅ CHECKLIST: Before Every Upload

- [ ] Keystore file exists: `ls -la trustnetid.keystore`
- [ ] Passwords verified: `keytool -list -v -keystore trustnetid.keystore -storepass trustnetid123`
- [ ] gradle.properties has correct values (see table in "SINGLE SOURCE OF TRUTH" section)
- [ ] Build succeeds locally: `./gradlew clean bundleRelease`
- [ ] Output file exists: `ls -lh app/build/outputs/bundle/release/app-release.aab`
- [ ] Logged into Google Play Console
- [ ] App in correct project (TrustNetID, not another app)
- [ ] Upload track is correct (Internal testing vs Production)
- [ ] Release notes prepared
- [ ] All required fields filled in

---

## 📚 Related Documentation

- `APP_SIGNING_GUIDE.md` - Original signing setup guide (superseded by this document)
- `KEYSTORE_AND_SIGNING_RECORD.md` - Outdated keystore record (INCORRECT - has wrong password)
- `android-app/build.gradle.kts` - Gradle signing configuration
- `android-app/gradle.properties` - Build properties (CONTAINS PASSWORDS - BAD PRACTICE)

---

## 🔄 Version History

| Date | Change | Author |
|------|--------|--------|
| Nov 4, 2026 | Created authoritative signing guide after root cause analysis of Google Play upload failure | Copilot (AI) |
| Nov 2, 2026 | Keystore added to git (BAD PRACTICE) in commit bef2fb1 | Original |
| Sept 30, 2026 | Conflicting documentation created (APP_SIGNING_GUIDE vs KEYSTORE_AND_SIGNING_RECORD) | Original |

---

## 📞 Support

**If build fails:**
1. Check the error message against "Troubleshooting Build Failures" table above
2. Verify keystore exists: `ls -la trustnetid.keystore`
3. Verify passwords: `keytool -list -v -keystore trustnetid.keystore -storepass trustnetid123`
4. Check gradle.properties values against "SINGLE SOURCE OF TRUTH" table

**If Google Play rejects upload:**
1. Check error message in Google Play Console
2. Compare SHA1 fingerprint with our keystore SHA1 in "SINGLE SOURCE OF TRUTH" table
3. If they don't match, see "IF: Google Play Signing Key Mismatch Occurs" section
4. If they match, the issue is something else - check Google Play Console for other error details

---

**Last Updated:** November 4, 2026  
**Next Review:** When any changes made to keystore or signing process  
**Owner:** Development team / AI agents working on TrustNetID
