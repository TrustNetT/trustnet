# TrustNetID Signing: Quick Reference Card

**PRINT THIS OR BOOKMARK IT** - Used every time you build for release

---

## 🎯 The Only 3 Things You Need to Know

### 1. Single Password: `trustnetid123`

```
Keystore password: trustnetid123
Key password:      trustnetid123
```

**❌ DO NOT use:** `TrustNetID025` (WRONG - will fail)

### 2. Keystore Location: `trustnetid.keystore`

```
Full path: ~/wip/priv/trustnet-wip/trustnetid.keystore
From android-app: ../trustnetid.keystore
```

**✅ DO verify it exists:** 
```bash
ls -la trustnetid.keystore
```

### 3. Build Command: `./gradlew bundleRelease`

```bash
cd ~/wip/priv/trustnet-wip/android-app
./gradlew bundleRelease
```

**✅ Expect:** `BUILD SUCCESSFUL`  
**❌ If fails:** See GOOGLE_PLAY_TROUBLESHOOTING.md

---

## ⚠️ Common Mistakes (DON'T DO THESE)

| ❌ WRONG | ✅ RIGHT |
|---------|---------|
| Create new keystore | Use existing keystore |
| Use password `TrustNetID025` | Use password `trustnetid123` |
| Edit gradle.properties passwords | Keep passwords as-is (already correct) |
| Commit keystore to git | Keep in external backup only |
| Upload from different machine | Use trustnet-wip directory |

---

## 🔧 Before You Build

```bash
# 1. Check keystore exists
ls -la trustnetid.keystore

# 2. Check password works
keytool -list -v -keystore trustnetid.keystore -storepass trustnetid123
# Expected: Should show certificate details (no password error)

# 3. Check gradle.properties
cat android-app/gradle.properties | grep TRUSTNET

# Expected:
# TRUSTNET_STORE_PASSWORD=trustnetid123
# TRUSTNET_KEY_ALIAS=trustnetid
# TRUSTNET_KEY_PASSWORD=trustnetid123
```

---

## 🏗️ Build & Upload

```bash
# Build
cd ~/wip/priv/trustnet-wip/android-app
./gradlew clean bundleRelease

# Expected output: BUILD SUCCESSFUL
# Bundle location: app/build/outputs/bundle/release/app-release.aab

# Upload
# 1. Go to: https://play.google.com/console
# 2. TrustNetID app → Internal testing → Create new release
# 3. Upload: app/build/outputs/bundle/release/app-release.aab
# 4. Fill in release notes
# 5. Publish
```

---

## 🆘 If Something Goes Wrong

| Error | Solution |
|-------|----------|
| `Keystore password was incorrect` | Password in gradle.properties is wrong (should be `trustnetid123`) |
| `Keystore file not found` | Keystore missing - check it exists and path is correct |
| `SHA1 signing key mismatch` | Google Play has different key registered - see GOOGLE_PLAY_TROUBLESHOOTING.md |
| Build hangs or timeout | Try `./gradlew --stop` then rebuild |

**For detailed troubleshooting:** See `docs/technical/GOOGLE_PLAY_TROUBLESHOOTING.md`

---

## 📚 Full Documentation

| File | Purpose |
|------|---------|
| `ANDROID_APP_SIGNING_AND_GOOGLE_PLAY.md` | Complete guide with all details |
| `GOOGLE_PLAY_TROUBLESHOOTING.md` | Problem scenarios and solutions |
| This file | Quick reference for daily use |

---

## ✅ Success Indicators

- ✅ Keystore password check succeeds (no error)
- ✅ Build shows `BUILD SUCCESSFUL`
- ✅ Output file exists: `app/build/outputs/bundle/release/app-release.aab`
- ✅ Google Play accepts upload (no SHA1 error)
- ✅ Testers receive app within 1-2 hours

---

**Last Updated:** November 4, 2026

**Keep this handy for every release build!**
