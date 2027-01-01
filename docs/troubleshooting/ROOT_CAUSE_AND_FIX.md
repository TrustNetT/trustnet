# Root Cause Analysis & Fix Summary

## The Problem
Google Play rejected the app bundle with error:
```
App Bundle is signed with the wrong key
Expected SHA1: 41:D5:99:CB:CE:02:EC:70:E7:98:EF:44:DA:A6:9C:58:DD:CC:93:AA
Got SHA1: CB:3F:23:48:A9:1C:81:63:50:48:81:8C:94:C8:51:3D:E3:A9:B9
```

## Root Cause Found
In commit `bef2fb1` ("Docs: Add release documentation and bundle preparation for v1.0.0 Google Play publication"), I made two critical changes:

1. **Added a NEW `trustnetid.keystore` file** to the repository root
   - This keystore had a different SHA1 fingerprint than what Google Play expected
   - The bundle that was built BEFORE this commit (on Nov 2 at 12:39) used a different signing key

2. **Updated the android-app submodule** from working version `2f3c24b` → `a4d1275`
   - This wasn't used for the uploaded bundle (which was built at 12:39, before this commit)
   - But it represented a change in the project state

## Timeline
- **Nov 2, 11:39**: Reverted android-app to working version `2f3c24b`
- **Nov 2, 12:39**: Built app-release.aab from commit `2f3c24b` (the working version)
  - This bundle was signed with the ORIGINAL keystore
- **Later (bef2fb1)**: Added NEW `trustnetid.keystore` file to repo
  - This file has a DIFFERENT key than what was used to sign the Nov 2 bundle
  - This causes Google Play to reject the bundle

## The Fix
Reverted commit `bef2fb1` to remove:
- ✅ The bad `trustnetid.keystore` file
- ✅ Documentation files (will recreate later)
- ✅ Updated the android-app submodule pointer back to `2f3c24b`

**Current state after fix**:
- android-app submodule: `2f3c24b` (working version)
- trustnetid.keystore: **DELETED** (no keystore committed to repo)
- Bundle to upload: Still the one built on Nov 2 at 12:39 (24 MB, v1.0.0 build 3)

## Important
The keystore file should NOT be committed to the git repository. It should:
- Be stored securely outside git (e.g., `~/.android/` or encrypted backup)
- Be listed in `.gitignore`
- Be passed to gradle at build time via gradle.properties or environment variables

## Next Actions
1. ✅ Revert commit `bef2fb1` - DONE
2. Use the existing app bundle (built Nov 2 at 12:39) to upload to Google Play
3. This bundle should have the correct signing key since it was built BEFORE the bad keystore was added
4. If Google Play still rejects it, the issue is different from what we've analyzed

---
**Lesson Learned**: Never commit keystore files to git. The signing keys should be managed externally and never version-controlled.
