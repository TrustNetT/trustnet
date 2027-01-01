# TrustNetID - Google Play Internal Testing & Publishing Guide

**App**: TrustNetID v1.0.0 MVP  
**Date**: September 30, 2026  
**Release Bundle**: `app-release.aab` (24 MB)  
**Status**: Ready for distribution

---

## 🚀 Quick Start: Two Publishing Options

| Option | Timeline | Use Case | Testers |
|--------|----------|----------|---------|
| **Internal Testing** | Instant (no review) | Beta testing with selected people | Up to 100 |
| **Production** | 24-72 hours (review) | Public release on Play Store | Unlimited |

**For today**: We'll do **Internal Testing** so selected people can download and test.

---

## 📋 SECTION 1: Google Play Console Setup

### Step 1A: Create Google Play Developer Account (if needed)

**Cost**: $25 one-time fee  
**Time**: 5 minutes

1. Go to https://play.google.com/apps/publish
2. Sign in with your Google account
3. Pay $25 developer registration fee
4. Accept developer agreement
5. Complete your business profile

**If you already have an account**: Skip to Step 2

### Step 1B: Access Your TrustNetID App

1. Open Google Play Console: https://play.google.com/console
2. Look for **TrustNetID** in your apps list
3. Click to open the app dashboard

---

## 🧪 SECTION 2: Internal Testing Setup (Fastest Path - Recommended for Today)

### Step 2A: Upload Release Bundle to Internal Testing Track

**Time**: 5 minutes

1. In left menu: **Test and release** → **Internal testing**
2. Click **"Create new release"**
3. In the "App bundles" section, click **"Browse files"**
4. Select the bundle you just built:
   ```
   ~/GitProjects/TrustNet/trustnet-wip/android-app/app/build/outputs/bundle/release/app-release.aab
   ```
5. Click **"Upload"** (wait 1-2 minutes for processing)

**Success indicators**:
- ✅ File uploaded shows: "Verified with target API 34"
- ✅ No error messages (all green checkmarks)
- ✅ Shows "app-release.aab" in release section

### Step 2B: Add Release Notes

1. Scroll down to **"Release notes"** section
2. Click the language (English)
3. Add:
   ```
   Internal testing version - MVP release
   
   Features:
   - Passport OCR scanning
   - Automatic MRZ detection
   - SHA-256 token generation
   - Document alignment guidance
   ```
4. Click **"Save"**

### Step 2C: Review and Start Rollout

1. Scroll to top, click **"Save and review"**
2. Review summary (should show all green ✅):
   - ✅ App bundle uploaded
   - ✅ Release notes added
   - ✅ Minimum and target API verified
3. Click **"Start rollout to Internal testing"**
4. Confirm: **"Release to internal testing"**

**Done!** Release is now live in internal testing. ✅

---

## 👥 SECTION 3: Add Testers & Share Test Link

### Step 3A: Create or Invite Testers

1. In **Internal testing** page, find **"Testers"** section
2. Click **"Invite testers"** or **"Manage testers"**
3. Add email addresses:
   ```
   person1@example.com
   person2@example.com
   person3@example.com
   ```
4. Click **"Save"**

### Step 3B: Get Test Invite Link

1. In **Internal testing** page, find the test link section
2. Click **"Copy link"** (or manually find "Join as a tester" link)
3. Link looks like: `https://play.google.com/apps/testing/com.trustnetid.app`

### Step 3C: Share with Testers

Send testers this email template:

```
Subject: TrustNetID Beta - Test Our New App

Hi [Tester Name],

We're launching TrustNetID, a mobile identity verification app using 
passport OCR. We'd love your feedback!

Click this link to join as a beta tester:
[PASTE TEST LINK HERE]

After clicking:
1. Tap "Join as a tester"
2. Go to Play Store
3. Search for "TrustNetID"
4. Download and install

The app allows you to:
- Scan your passport with camera
- Extract MRZ data (names, document number, dates)
- Generate a unique verification token

Please test and send feedback to: [YOUR EMAIL]

Thank you!
```

---

## ✅ SECTION 4: Managing Testers & Versions

### Viewing Tester Feedback

1. **Internal testing** → **Testers** section
2. See list of testers and their status
3. Google Play shows crash reports and reviews from testers
4. Testers can leave ratings/reviews (private to internal testing)

### Uploading New Versions While Testing

1. Make changes to your app code
2. Build new release:
   ```bash
   cd ~/GitProjects/TrustNet/trustnet-wip/android-app
   ./gradlew clean bundleRelease
   ```
3. In Play Console → **Internal testing** → **Create new release**
4. Upload new `.aab` file
5. Click **"Start rollout to Internal testing"**

**Testers automatically get the update!** No need to re-invite them.

---

## 🌍 SECTION 5: Promotion to Production (After Testing)

When testing is complete and you're ready for public launch:

### Step 5A: Copy Release to Production

1. In **Internal testing** section, find your approved release
2. Click **"Promote release"** (or three-dot menu)
3. Select **"Production"** track
4. Click **"Promote"**

### Step 5B: Complete Store Listing (Required for Production)

**Time**: 20-30 minutes

Before launching to production, you MUST complete:

#### 5B1: Store Listing

Left menu → **Store listing**

- **App name**: TrustNetID
- **Short description** (80 chars max):
  ```
  Verify your identity with passport OCR technology
  ```
- **Full description**:
  ```
  TrustNetID is a mobile identity verification app that uses advanced 
  optical character recognition (OCR) to extract and validate passport data.
  
  FEATURES:
  ✓ Instant passport scanning with automatic MRZ detection
  ✓ Secure SHA-256 token generation for identity verification
  ✓ Real-time document alignment feedback
  ✓ Privacy-first: All processing happens on your device
  
  HOW IT WORKS:
  1. Point camera at your passport
  2. App automatically detects and captures the document
  3. Extracts names, document number, dates
  4. Generates unique verification token
  5. Use token to verify identity in TrustNet
  
  PRIVACY:
  This MVP version processes all data locally on your device. 
  No data is transmitted to external servers or third parties.
  ```

#### 5B2: Screenshots (4-8 required)

Upload phone screenshots showing:
1. Welcome/Document Type screen
2. Camera capture with alignment
3. Data confirmation screen
4. Success screen with token

**Size**: 9:16 (vertical) aspect ratio

#### 5B3: Feature Graphic

- **Size**: 1024×500 px
- Create simple banner with your app name and tagline
- Upload as `feature_graphic.png`

#### 5B4: Icon (512×512 px)

Already built from your app resources.

#### 5B5: Privacy Policy (REQUIRED)

Create privacy policy document:

**Option 1**: Host on website (e.g., yoursite.com/privacy)

**Option 2**: Use Google Sites (free):
1. Go to https://sites.google.com
2. Create new site
3. Add privacy policy text (see template below)
4. Publish
5. Copy URL

**Option 3**: Use GitHub Pages (free)

**Privacy Policy Template**:
```markdown
# Privacy Policy - TrustNetID

Last Updated: September 30, 2026

## Data Collection
We do not collect personal data from your device.

## Data Processing
All document processing happens locally on your device. 
No data is sent to external servers.

## Data Storage
Captured passport information is displayed temporarily during verification.
It is not stored persistently on your device or our servers.

## Third-party Services
This app does not use analytics, ads, or tracking services.

## Changes
We may update this policy in future versions.

## Contact
[Your email address]
```

Then paste the URL in Play Console → **Store listing** → **Privacy policy**

#### 5B6: Content Rating (Questionnaire)

Left menu → **Content rating**

Answer quick questionnaire (2-3 minutes):
- Violence: No
- Sexual content: No
- Substance abuse: No
- Profanity: No
- Gambling: No
- Ads: No

Get automatic rating (usually PEGI 3 or equivalent)

#### 5B7: Pricing & Distribution

Left menu → **Pricing and distribution**

- Select **Free**
- Choose countries to distribute (minimum: your home country)
- Enable all distribution options (checkboxes)

### Step 5C: Submit for Review

1. Go to **Release** → **Production**
2. Click **"Review release"**
3. Read the pre-submission checklist:
   - ✅ App complies with Google Play policies
   - ✅ Privacy policy URL is set
   - ✅ Content rating completed
   - ✅ You're authorized to submit
4. Check all boxes
5. Click **"Start rollout to Production"**
6. Confirm: **"Release to Production"**

**Done!** Your app is now submitted for review. 📤

### Step 5D: Monitor Review Status

- Check email for Google Play notifications
- In Play Console → **Release** → **Production**, see status:
  - "Pending review" (24-72 hours)
  - "In review"
  - "Approved" ✅ (app goes live!)
  - "Rejected" (fix issues and resubmit)

---

## 🔐 Signing & Security

### App Signing Certificate

Google Play requires a signed APK. Your certificate:
- **Location**: `~/GitProjects/TrustNet/trustnet-wip/android-app/trustnetid.keystore`
- **Alias**: trustnetid
- **Validity**: 10,000 days (until ~2053)
- **Status**: ✅ Configured in gradle.properties

**IMPORTANT**: Keep this keystore safe!
- Required for all future app updates
- If lost, you cannot update the app
- Backup location: Save in secure folder or password manager

---

## 📊 Monitoring & Metrics

After launch, track your app:

**Left menu → Statistics**:
- Install growth
- Crash rates
- User ratings
- Retention rates

**Left menu → Reviews**:
- See user feedback
- Respond to reviews
- Track rating trends

**Left menu → Crashes & ANRs**:
- See any crash reports
- Debug and fix issues
- Push updates

---

## 🚨 Troubleshooting

### Issue: "App bundle rejected - invalid signature"
**Solution**: Rebuild and ensure gradle.properties has correct keystore config

### Issue: "Review rejected - app doesn't work"
**Solution**: 
- Test app locally thoroughly
- Check device orientation (should work in portrait)
- Verify camera permission is requested
- Ensure token displays correctly

### Issue: "Privacy policy URL error"
**Solution**: 
- Privacy policy must be publicly accessible
- Use https:// (not http://)
- Verify URL opens in browser
- If using Google Sites, ensure "published" not "draft"

### Issue: "Need to add screenshots"
**Solution**: 
1. Run app on device
2. Press volume-down + power to screenshot
3. Upload 4-5 screenshots showing main screens
4. Screenshots must be 16:9 aspect ratio (or 9:16 for phone)

---

## 📱 Your Release Checklist

### Before Internal Testing
- [x] Build release bundle: `./gradlew bundleRelease`
- [x] Bundle created: 24 MB
- [x] Upload to Play Console
- [x] Add release notes
- [x] Start rollout to internal testing
- [x] Add tester emails
- [x] Get test link
- [x] Share with testers

### Before Production Launch
- [ ] Complete store listing (name, description, screenshots)
- [ ] Upload 4+ screenshots
- [ ] Upload feature graphic (1024×500)
- [ ] Add privacy policy URL
- [ ] Complete content rating questionnaire
- [ ] Set pricing (Free)
- [ ] Choose distribution countries
- [ ] Review all details are correct
- [ ] Submit for review
- [ ] Wait for approval (24-72 hours)
- [ ] Check email for launch notification
- [ ] App goes live on Play Store ✅

---

## 📞 Quick Reference Links

| Task | Link |
|------|------|
| Google Play Console | https://play.google.com/console |
| Android Docs | https://developer.android.com/guide |
| Play Policy | https://play.google.com/about/developer-content-policy/ |
| Privacy Policy Generator | https://app-privacy-policy-generator.com/ |
| Google Sites (free hosting) | https://sites.google.com |

---

## 🎯 Timeline Summary

```
TODAY (Sep 30)
├── Build Release Bundle ✅ (20 seconds)
├── Create Play Console App (if needed) (5 min)
├── Upload to Internal Testing (5 min)
├── Add Testers & Share Link (5 min)
└── Testers can download IMMEDIATELY! 🎉

AFTER TESTING (When ready for public)
├── Complete Store Listing (20-30 min)
├── Add Screenshots & Media (15-20 min)
├── Set Privacy Policy (5 min)
├── Answer Content Rating (3 min)
├── Submit for Review (2 min)
└── Wait 24-72 Hours for Approval ⏳

LAUNCH DAY
└── App Live on Play Store 🚀
```

---

## 💡 Pro Tips

1. **Test thoroughly before inviting testers**
   - Run app locally first
   - Test all features (camera, OCR, token generation)
   - Verify with multiple test passports

2. **Gather feedback from testers**
   - Ask specific questions (camera quality, UI clarity, etc.)
   - Read Play Console reviews/ratings
   - Note common issues for fixes

3. **Iterate quickly**
   - Build new version with fixes
   - Upload new bundle to internal testing
   - Testers get automatic updates (no re-invite needed)

4. **Screenshots matter**
   - Show app working, not just welcome screen
   - Use 4+ screenshots to tell the story
   - Include captions explaining each screen

5. **Privacy policy is critical**
   - Must be accessible (https://)
   - Clearly state data handling
   - Required for all apps

6. **Version your releases**
   - Internal testing versions: 1.0.0-beta
   - Production versions: 1.0.0, 1.0.1, etc.
   - Update version code each time you upload

---

**Status**: Ready to publish! 🚀  
**Next Step**: Follow Section 2 above to upload to internal testing NOW.
