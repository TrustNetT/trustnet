# TrustNetID - Keystore & Signing Record

**Date Created**: September 30, 2026  
**App Name**: TrustNetID  
**Package Name**: com.trustnetid.app  
**Status**: ✅ Production Keystore Created

---

## 🔐 Keystore Information

### Certificate Details

| Field | Value |
|-------|-------|
| **Common Name (CN)** | Julio Cesar Garcia |
| **Organization Unit (OU)** | Tech |
| **Organization (O)** | TrustNet |
| **Locality (L)** | London |
| **State/Province (ST)** | London |
| **Country Code (C)** | England |
| **Algorithm** | RSA 2048-bit |
| **Signature Algorithm** | SHA384withRSA |
| **Validity Period** | 10,000 days (~27 years) |
| **Expiry Date** | September 24, 2053 |

### File Location

```
~/GitProjects/TrustNet/trustnet-wip/android-app/trustnetid.keystore
```

**File Size**: 2.8 KB  
**Permissions**: User-readable (chmod 600 recommended for security)

### Credentials

```
Keystore Password: TrustNetID025
Key Alias: trustnetid
Key Password: TrustNetID025
```

⚠️ **IMPORTANT**: Store this password securely in your password manager!

---

## 📁 Gradle Configuration

### gradle.properties

**Location**: `~/GitProjects/TrustNet/trustnet-wip/android-app/gradle.properties`

**Signing Configuration** (Lines 15-25):
```properties
# Keystore file location (relative to app root)
TRUSTNET_STORE_FILE=trustnetid.keystore

# Keystore password
TRUSTNET_STORE_PASSWORD=TrustNetID025

# Key alias (certificate name within keystore)
TRUSTNET_KEY_ALIAS=trustnetid

# Key password (same as keystore password is fine)
TRUSTNET_KEY_PASSWORD=TrustNetID025
```

### app/build.gradle.kts

**Location**: `~/GitProjects/TrustNet/trustnet-wip/android-app/app/build.gradle.kts`

**Signing Config** (Lines with signingConfigs block):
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

---

## 🔄 Build Workflow

### Creating Signed Release Bundle

**Command**:
```bash
cd ~/GitProjects/TrustNet/trustnet-wip/android-app

# Clean build (recommended for first-time builds)
./gradlew clean bundleRelease

# Or just rebuild without cleaning
./gradlew bundleRelease
```

**Output Location**:
```
app/build/outputs/bundle/release/app-release.aab
```

**Output Size**: ~24 MB

**Expected Build Time**: 13-20 seconds

### Build Success Indicators

✅ Console shows: `BUILD SUCCESSFUL`  
✅ Output file exists and is 24+ MB  
✅ No errors about "keystore not found" or "password incorrect"

---

## 📤 Google Play Upload

### Manual Upload

1. **Open Google Play Console**: https://play.google.com/console
2. **Select App**: TrustNetID
3. **Navigate**: Test and release → Internal testing
4. **Create Release**: Click "Create new release"
5. **Upload Bundle**: 
   - Select: `app/build/outputs/bundle/release/app-release.aab`
   - Wait for upload (1-2 minutes)
6. **Verify Upload**: ✅ "Verified with target API 34"

### Automated Upload (Future Script)

To automate future uploads, you could use:
```bash
bundletool upload-bundle \
  --bundle=app/build/outputs/bundle/release/app-release.aab \
  --key=<API_KEY>
```

---

## 🔒 Security & Backup

### Keystore Backup

**Backup Location** (Create one):
```bash
# Create backup
cp ~/GitProjects/TrustNet/trustnet-wip/android-app/trustnetid.keystore \
   ~/trustnetid.keystore.backup

# Verify backup
ls -lh ~/trustnetid.keystore.backup
```

### Protection

- ✅ Keystore is in `.gitignore` (NOT committed to git)
- ✅ gradle.properties is NOT committed with real passwords
- ⚠️ If you lose this keystore, you CANNOT update the app on Play Store

### Recommended Security

1. **Password Manager**: Store password in 1Password, LastPass, or Bitwarden
2. **Encrypted Backup**: Store backup on encrypted external drive or secure cloud
3. **Access Control**: Restrict access to keystore file (chmod 600)

---

## 📋 Troubleshooting

### Issue: "BUILD FAILED - Keystore file not found"

**Solution**: Verify keystore location
```bash
cd ~/GitProjects/TrustNet/trustnet-wip/android-app
ls -lh trustnetid.keystore
```

Should show 2-3 KB file. If not found:
1. Check gradle.properties for correct TRUSTNET_STORE_FILE path
2. Keystore should be in android-app/ root (same directory as build.gradle.kts)

### Issue: "Keystore password incorrect"

**Solution**: 
1. Verify password in gradle.properties: `TRUSTNET_STORE_PASSWORD=TrustNetID025`
2. If changed, update both gradle.properties lines:
   - `TRUSTNET_STORE_PASSWORD`
   - `TRUSTNET_KEY_PASSWORD`
3. Rebuild: `./gradlew bundleRelease`

### Issue: "Bundle not signed" error in Play Console

**Solution**:
1. Verify gradle.properties has correct credentials
2. Delete old bundle and rebuild:
   ```bash
   ./gradlew clean bundleRelease
   ```
3. Reupload to Google Play Console

### Issue: "Certificate has expired"

**Timeline**: Won't happen until September 2053 (27 years from creation)

---

## 📚 Related Documentation

| Document | Purpose |
|----------|---------|
| [APP_SIGNING_GUIDE.md](APP_SIGNING_GUIDE.md) | Comprehensive signing guide (8 sections) |
| [APP_SIGNING_QUICK_START.md](APP_SIGNING_QUICK_START.md) | Quick reference (3 steps) |
| [GOOGLE_PLAY_PUBLICATION_GUIDE.md](GOOGLE_PLAY_PUBLICATION_GUIDE.md) | Full Play Store publication |
| [GOOGLE_PLAY_INTERNAL_TESTING_GUIDE.md](GOOGLE_PLAY_INTERNAL_TESTING_GUIDE.md) | Internal testing track setup |

---

## 🔍 Verification Checklist

After creating keystore:
- [ ] Keystore file exists: `trustnetid.keystore` (2-3 KB)
- [ ] gradle.properties updated with password: `TrustNetID025`
- [ ] Build successful: `./gradlew bundleRelease` → BUILD SUCCESSFUL
- [ ] Bundle created: `app-release.aab` (~24 MB)
- [ ] Password stored securely
- [ ] Backup created

---

## 📝 Git Commits Related to Signing

**Commit**: `a0851fc` - "Add: Complete app signing configuration and guides"
- Added APP_SIGNING_GUIDE.md (8 sections, 420+ lines)
- Added APP_SIGNING_QUICK_START.md
- Updated .gitignore to protect keystore
- Added signing config to gradle.properties

**Commit**: Modified gradle.properties
- Updated TRUSTNET_STORE_PASSWORD to: `TrustNetID025`
- Updated TRUSTNET_KEY_PASSWORD to: `TrustNetID025`

---

## 🚀 Next Steps

1. **Completed**: ✅ Keystore created
2. **Completed**: ✅ gradle.properties configured
3. **Completed**: ✅ Signed bundle built (app-release.aab)
4. **Next**: Upload to Google Play Console (see [GOOGLE_PLAY_INTERNAL_TESTING_GUIDE.md](GOOGLE_PLAY_INTERNAL_TESTING_GUIDE.md))
5. **Future Releases**: Rebuild bundle with `./gradlew bundleRelease` and upload

---

## 📞 Quick Reference Commands

| Task | Command |
|------|---------|
| Check keystore | `ls -lh trustnetid.keystore` |
| Build signed bundle | `./gradlew bundleRelease` |
| Clean build | `./gradlew clean bundleRelease` |
| Find built bundle | `ls -lh app/build/outputs/bundle/release/app-release.aab` |
| View gradle config | `cat gradle.properties \| grep TRUSTNET` |
| Verify bundle signed | `jarsigner -verify app/build/outputs/bundle/release/app-release.aab` |

---

**Document Last Updated**: September 30, 2026  
**Status**: Production Ready ✅
