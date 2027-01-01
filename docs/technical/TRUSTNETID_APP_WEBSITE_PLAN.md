# TrustNetID.app Website - Architecture & Implementation Plan

**Date**: October 2, 2026  
**Status**: Planning Phase  
**Domain**: trustnetid.app  
**App**: TrustNetID - Passport OCR & Identity Verification Mobile App

---

## 📋 Table of Contents

1. [Overview](#overview)
2. [Existing TrustNet Website Architecture](#existing-trustnet-website-architecture)
3. [TrustNetID.app Website Requirements](#trustnetid-app-website-requirements)
4. [Technical Architecture](#technical-architecture)
5. [Implementation Plan](#implementation-plan)
6. [Device Detection & Routing Strategy](#device-detection--routing-strategy)
7. [Required Pages](#required-pages)
8. [Design & Branding](#design--branding)
9. [AWS CloudFront Deployment](#aws-cloudfront-deployment)
10. [Timeline](#timeline)

---

## Overview

We need to create a professional website for **trustnetid.app** (the mobile passport OCR verification app) that:
- Serves as landing page and marketing hub
- Detects device type (desktop vs mobile)
- Routes users appropriately (landing page for desktop, app store for mobile)
- Includes compliance pages (privacy policy, terms, help)
- Matches app design aesthetic
- Uses AWS CloudFront like other TrustNet domains

**Domain**: trustnetid.app (newly purchased)  
**App Stores**:
- iOS: https://apps.apple.com/app/... (coming)
- Android: https://play.google.com/apps/testing/com.trustnetid.app (internal testing now)

---

## Existing TrustNet Website Architecture

### Current Sites (Successfully Operating)

| Domain | Purpose | Tech Stack | Status |
|--------|---------|-----------|--------|
| trustnet.services | Professional services offering | Astro + S3 + CloudFront | Live |
| trustnet.technology | Technology documentation & features | Astro + S3 + CloudFront | Live |
| trustnet-ltd.com | Corporate info / company page | Astro + S3 + CloudFront | Live |

### Technology Stack Analysis

**Framework**: **Astro** (Static Site Generator)
- Minimal JavaScript (ships zero JS by default)
- Fast builds and deployments
- Perfect for static marketing sites + CloudFront
- Component-based architecture
- Built-in image optimization

**Files Structure**:
```
trustnet-services-web/
├── src/
│   ├── pages/              # Astro file-based routing
│   │   ├── index.astro     # / (home)
│   │   └── es/             # /es (Spanish)
│   ├── components/         # Reusable components
│   │   ├── Header.astro
│   │   ├── Hero.astro
│   │   └── GlobalNetwork.astro
│   ├── layouts/            # Page layouts
│   │   └── Base.astro      # Main layout wrapper
│   ├── styles/
│   │   └── global.css
│   └── translations.ts     # i18n support
├── public/                 # Static files
│   ├── trustnet-logo.png
│   └── favicon.svg
├── astro.config.mjs        # Astro configuration
├── package.json
└── tsconfig.json
```

**Key Config** (astro.config.mjs):
```javascript
import { defineConfig } from "astro/config";

export default defineConfig({
  output: "static",                    // Static build only
  site: "https://trustnet.services",   // Base URL
  trailingSlash: "always"              // /path/index.html routing
});
```

### Deployment Method

**Local Development** → **Git Commit** → **AWS S3 Upload** → **CloudFront Cache Invalidation**

**Infrastructure**:
- **S3 Bucket**: Stores built HTML/CSS/JS files
- **CloudFront Distribution**: CDN cache + edge functions
- **Route53**: DNS routing (TrustNet account)
- **Terraform**: Infrastructure as Code (defines S3, CloudFront, DNS)

**Location**: `/trustnet-wip/terraform/trustnet-services/main.tf` (example)

### Design System & Branding

**Color Palette**:
- Primary: `#10b981` (Emerald green)
- Dark: `#059669` (Darker green)
- Text: `#1f2937` (Dark gray)
- Accent: `#fbbf24` (Amber)
- Background: White/`#f9fafb` (Light gray)

**Typography**:
- Font: "Inter" (Google Fonts)
- Weights: 400, 500, 600, 700, 800, 900

**Logo**: `/public/trustnet-logo.png` (used on all sites)

**Assets**:
- App icon: `trustnet_logo.png` (drawable in Android app)
- Favicon: `favicon.svg`

---

## TrustNetID.app Website Requirements

### 1. **Device Detection & Smart Routing**

**Desktop Users** (≥769px width):
- Show professional landing page
- Highlight app features
- Call-to-action buttons to app stores
- Links to documentation/privacy/help

**Mobile Users** (<768px width):
- Detect OS (iOS vs Android)
- Attempt to open app if installed (custom URL schemes)
- If app not installed → redirect to store
- Fallback landing page if app cannot open

### 2. **Compliance Pages Required**

| Page | Path | Purpose | Compliance |
|------|------|---------|-----------|
| Privacy Policy | /privacy | Data handling disclosure | Google Play, Apple App Store |
| Terms of Service | /terms | Legal terms | Required for production |
| Help/FAQ | /help | User support & troubleshooting | User support |
| Contact | /contact | Support contact info | User communication |
| About | /about | App info & company background | Marketing |

### 3. **App Store Compliance**

**Google Play Requires**:
- ✅ Privacy policy URL (must be publicly accessible)
- ✅ All HTTPS (no http://)
- ✅ Non-editable content (PDF not acceptable)
- ✅ Covers data collection, processing, storage

**Apple App Store Requires**:
- ✅ Privacy policy URL
- ✅ Terms of service (recommended)
- ✅ Contact information
- ✅ Support URL

### 4. **App Deep Linking**

**iOS Deep Link** (Universal Links):
```
https://trustnetid.app/download  → app-specific link
https://apps.apple.com/app/...   → App Store fallback
```

**Android Deep Link**:
```
https://trustnetid.app/download  → Custom scheme
market://details?id=com.trustnetid.app  → Play Store fallback
```

---

## Technical Architecture

### Project Structure

```
trustnetid-app-web/
├── src/
│   ├── pages/
│   │   ├── index.astro              # Home (device detection)
│   │   ├── privacy.astro            # Privacy policy
│   │   ├── terms.astro              # Terms of service
│   │   ├── help.astro               # Help/FAQ
│   │   ├── contact.astro            # Contact form/info
│   │   ├── about.astro              # About the app
│   │   └── download.astro           # Smart download page
│   ├── components/
│   │   ├── Header.astro
│   │   ├── Footer.astro
│   │   ├── Hero.astro
│   │   ├── Features.astro
│   │   ├── DeviceDetector.astro
│   │   ├── AppStoreButtons.astro
│   │   └── FAQSection.astro
│   ├── layouts/
│   │   ├── Base.astro               # Main page layout
│   │   └── LegalPage.astro          # For privacy/terms
│   ├── styles/
│   │   ├── global.css
│   │   ├── components.css
│   │   ├── responsive.css
│   │   └── animations.css
│   ├── scripts/
│   │   ├── device-detection.ts      # Device detection logic
│   │   ├── app-linking.ts           # Deep linking logic
│   │   └── analytics.ts             # Optional tracking
│   ├── assets/
│   │   ├── app-icon.png             # App icon
│   │   ├── screenshots/             # App screenshots
│   │   └── feature-graphics/        # Marketing assets
│   └── data/
│       └── content.ts               # Translations & content
├── public/
│   ├── trustnet-logo.png
│   ├── trustnetid-icon.png
│   ├── favicon.svg
│   ├── robots.txt
│   └── .well-known/
│       └── apple-app-site-association  # iOS deep linking
├── astro.config.mjs
├── package.json
├── tsconfig.json
└── README.md
```

### Device Detection Logic

**Client-side JavaScript** (in `src/scripts/device-detection.ts`):
```typescript
export function detectDevice() {
  const userAgent = navigator.userAgent;
  
  // Detect OS
  const isIOS = /iPad|iPhone|iPod/.test(userAgent);
  const isAndroid = /Android/.test(userAgent);
  const isMobile = isIOS || isAndroid || window.innerWidth < 768;
  
  return { isIOS, isAndroid, isMobile };
}

export function launchApp() {
  const { isIOS, isAndroid } = detectDevice();
  
  if (isIOS) {
    // Try Universal Link first
    window.location.href = 'https://trustnetid.app/app-link-ios';
    // Fallback after 2 seconds
    setTimeout(() => {
      window.location.href = 'https://apps.apple.com/app/...';
    }, 2000);
  } else if (isAndroid) {
    // Try app link first
    window.location.href = 'intent://trustnetid/app#Intent;package=com.trustnetid.app;end';
    // Fallback after 2 seconds
    setTimeout(() => {
      window.location.href = 'https://play.google.com/store/apps/details?id=com.trustnetid.app';
    }, 2000);
  }
}
```

### Design Decisions

| Aspect | Decision | Reasoning |
|--------|----------|-----------|
| **Framework** | Astro | Fast, simple, SSG-perfect for static sites |
| **CSS** | Inline/Global CSS | No build complexity, matches existing sites |
| **Routing** | File-based (Astro) | Simple and automatic URL structure |
| **Device Detection** | Client-side JS | Works better for deep linking, no build overhead |
| **Hosting** | AWS S3 + CloudFront | Consistent with other TrustNet sites |
| **DNS** | Route53 | Same account management, TrustNet infrastructure |

---

## Implementation Plan

### Phase 1: Project Setup (2 hours)

**Tasks**:
1. Create `/trustnetid-app-web/` directory in `trustnet-wip`
2. Initialize Astro project with Pnpm
3. Copy design system from `trustnet-services-web`
4. Set up basic structure (layouts, components, pages)
5. Configure `astro.config.mjs` for trustnetid.app domain

**Commands**:
```bash
cd ~/GitProjects/TrustNet/trustnet-wip
pnpm create astro@latest trustnetid-app-web -- --template minimal
cd trustnetid-app-web
pnpm install
```

**Output**: Working Astro project with home page running on localhost:3000

### Phase 2: Home Page & Device Detection (3 hours)

**Tasks**:
1. Create desktop landing page component
2. Implement device detection (mobile vs desktop)
3. Add app store buttons (iOS/Android)
4. Mobile-optimized view
5. Add smooth animations and hero section

**Components to Build**:
- `Hero.astro` - Main landing section
- `Features.astro` - App features showcase
- `AppStoreButtons.astro` - Download links
- `DeviceDetector.astro` - Smart routing

**Design**: Match app UI with emerald green color scheme

### Phase 3: Compliance Pages (2 hours)

**Pages to Create**:
1. **Privacy Policy** (`/privacy`)
   - Data collection practices
   - Passport data handling (processed locally)
   - No external transmissions
   - Cookie policy (if applicable)

2. **Terms of Service** (`/terms`)
   - Acceptable use
   - Liability disclaimer
   - Warranty disclaimer
   - Intellectual property

3. **Help/FAQ** (`/help`)
   - Common questions
   - Troubleshooting guide
   - Feature explanations
   - Contact support

4. **Contact** (`/contact`)
   - Email: support@trustnetid.app
   - Form or simple contact info
   - Support hours

5. **About** (`/about`)
   - TrustNet company info
   - App mission statement
   - Security statement

### Phase 4: Deep Linking & App Launch (2 hours)

**Tasks**:
1. Implement `/download` smart route
2. Set up Android intent links
3. Configure iOS Universal Links
4. Add `.well-known/apple-app-site-association`
5. Test app linking on real devices

### Phase 5: Styling & Responsiveness (2 hours)

**Tasks**:
1. Global CSS with design system
2. Responsive breakpoints (mobile, tablet, desktop)
3. Dark mode support (optional)
4. Loading states and animations
5. Print-friendly CSS (for policy pages)

### Phase 6: Testing & Local Review (1 hour)

**Tasks**:
1. Test all pages on desktop
2. Test responsive design (mobile/tablet)
3. Test device detection logic
4. Verify all links work
5. Run Astro build and preview production build
6. Screenshot all pages for user review

---

## Device Detection & Routing Strategy

### Desktop User Flow (Width ≥ 769px)

```
1. User visits trustnetid.app
   ↓
2. Desktop layout loads
   - Hero section with app description
   - Feature highlights
   - Screenshots carousel
   - "Download Now" buttons (App Store + Play Store)
   - Links to Help, Privacy, Terms
   ↓
3. User clicks "Download" button
   - Links to direct app store URLs
   - Analytics tracked (optional)
```

### Mobile User Flow (Width < 768px)

```
1. User visits trustnetid.app
   ↓
2. Device detection runs (JavaScript)
   ↓
3. Attempt app launch:
   - iOS: Try Universal Link (2-second timeout)
   - Android: Try custom intent (2-second timeout)
   ↓
4. If app is installed:
   - App opens automatically
   - User begins identity verification
   ↓
5. If app not installed:
   - Timeout triggers fallback
   - Redirect to App Store / Play Store
   - User downloads and installs app
```

### Deep Link URLs

**Home redirect** (for app deeplinks):
- `trustnetid.app/app-link-ios` → App Universal Link → iOS app
- `trustnetid.app/app-link-android` → App intent → Android app

**Download page**:
- `trustnetid.app/download` → Smart redirect based on device

---

## Required Pages

### Page 1: Home (index.astro)

**Desktop View**:
- Header with logo and nav
- Hero section: "Verify Your Identity with Passport OCR"
- Feature cards (camera, OCR, token generation, security)
- Screenshots showing app in action
- CTA buttons: "Get on App Store" / "Get on Play Store"
- Footer with links

**Mobile View**:
- Compact header
- Mobile-optimized hero
- Single-column layout
- Large download buttons
- Minimal scrolling

### Page 2: Privacy Policy (/privacy.astro)

**Required Content**:
- Data collection disclosure
- Local processing statement
- No external transmission
- Storage and retention
- User rights
- Third-party services
- Policy updates
- Contact for privacy questions

**Format**: Legal document, scrollable, printable

### Page 3: Terms of Service (/terms.astro)

**Required Content**:
- User responsibilities
- Liability disclaimers
- Warranty disclaimers
- Intellectual property rights
- Prohibited uses
- Termination policy
- Governing law

### Page 4: Help & FAQ (/help.astro)

**Sections**:
- How to use the app
- Camera tips
- Troubleshooting
- FAQ (common questions)
- Contact support

### Page 5: Contact (/contact.astro)

**Content**:
- Support email
- Contact form (optional)
- Business hours
- Social media links
- Developer contact

### Page 6: About (/about.astro)

**Content**:
- TrustNet mission
- App features
- Security & privacy commitment
- Team info (optional)
- Company links

### Page 7: Download Router (/download.astro)

**Logic**:
- Detect device type
- Redirect to appropriate store
- Track source/campaign (optional)

---

## Design & Branding

### Color Palette (Matching App)

| Color | Hex | Usage |
|-------|-----|-------|
| Primary Green | `#10b981` | Buttons, headers, accents |
| Dark Green | `#059669` | Hover states, gradients |
| Light Gray | `#f9fafb` | Backgrounds, alternating sections |
| Dark Gray | `#1f2937` | Text, body copy |
| Accent Orange | `#fbbf24` | Highlights, CTAs |
| White | `#ffffff` | Backgrounds, cards |

### Typography

- **Font Family**: Inter (from Google Fonts)
- **Heading Weights**: 700-900 (bold)
- **Body Weights**: 400-500 (regular/medium)
- **Sizes**: Responsive (18px mobile, 20px desktop for body)

### Components to Develop

1. **Header** - Logo, navigation, mobile menu
2. **Hero Section** - Large headline, subtext, CTA buttons
3. **Feature Cards** - Icon + description grid
4. **Screenshots Carousel** - App screenshot gallery
5. **CTA Buttons** - App store links with proper styling
6. **Footer** - Copyright, links, social
7. **Navigation** - Mobile menu, desktop nav
8. **Form Components** - Contact form (if needed)

### Logo & Assets

**Existing Assets**:
- App icon: `trustnetid_logo.png` (from Android drawable)
- TrustNet logo: Used across all TrustNet sites
- Favicon: `favicon.svg`

**New Assets Needed**:
- Screenshots from TrustNetID app (6-8 images)
- Feature graphics (1024×500px recommended)
- App icon for web (512×512px, favicon formats)

---

## AWS CloudFront Deployment

### Infrastructure Components

**1. S3 Bucket**:
- Name: `trustnetid-app` (simple and direct)
- Region: us-east-1 (CloudFront standard)
- Versioning: Enabled
- Public access: Blocked (CloudFront access only)

**2. CloudFront Distribution**:
- Origin: S3 bucket (with Origin Access Control)
- Default behavior: Cache static assets
- Function: Index rewrite (handle `/path` → `/path/index.html`)
- SSL Certificate: AWS Certificate Manager (free)
- Cache TTL: 3600 seconds (1 hour)

**3. Route53 DNS**:
- Domain: trustnetid.app (already registered)
- Record type: A (CloudFront alias)
- Routing: Simple routing (no failover needed)

**4. Terraform Configuration**:
- Similar to `/terraform/trustnet-services/main.tf`
- New directory: `/terraform/trustnetid-app/`
- Variables for bucket name, domain, etc.

### Deployment Workflow

```
1. Local Development
   npm run dev        # Test on localhost:3000

2. Build Production
   npm run build      # Creates dist/ folder

3. Upload to S3
   aws s3 sync dist/ s3://trustnetid-app --delete

4. Invalidate CloudFront Cache
   aws cloudfront create-invalidation --distribution-id <ID> --paths "/*"

5. Verify Live
   Open https://trustnetid.app
```

### Security Configuration

- **HTTPS Only**: Redirect HTTP → HTTPS (CloudFront function)
- **CORS**: Set appropriate headers if needed
- **Security Headers**:
  - `X-Content-Type-Options: nosniff`
  - `X-Frame-Options: DENY`
  - `X-XSS-Protection: 1; mode=block`
  - `Referrer-Policy: strict-origin-when-cross-origin`

---

## Timeline

| Phase | Task | Duration | Status |
|-------|------|----------|--------|
| **Phase 1** | Project setup | 2 hours | Not started |
| **Phase 2** | Home page & device detection | 3 hours | Not started |
| **Phase 3** | Compliance pages | 2 hours | Not started |
| **Phase 4** | Deep linking & app launch | 2 hours | Not started |
| **Phase 5** | Styling & responsiveness | 2 hours | Not started |
| **Phase 6** | Local testing & review | 1 hour | Not started |
| **Phase 7** | AWS terraform & deployment | 2 hours | Pending |
| **Phase 8** | DNS & go-live | 1 hour | Pending |

**Total Duration**: ~15 hours (with breaks)

**Estimated Completion**: 1-2 working sessions

---

## Next Steps

### Immediate Actions (This Session)
1. ✅ Document existing architecture (DONE)
2. ✅ Create implementation plan (DONE)
3. Create local TrustNetID.app-web project
4. Build Phase 1-2 (setup + home page)
5. Get user approval before AWS deployment

### User Review Checkpoint
- User reviews local site on localhost
- Checks design consistency with app
- Approves content and copy
- Tests device detection on phone (if available)
- **THEN** proceed to AWS deployment

---

## References

**Existing Sites** (models to follow):
- `~/GitProjects/TrustNet/trustnet-wip/trustnet-services-web/`
- `~/GitProjects/TrustNet/trustnet-wip/trustnet-technology-web/`
- `~/GitProjects/TrustNet/trustnet-wip/trustnet-ltd-web/`

**Terraform** (infrastructure patterns):
- `~/GitProjects/TrustNet/trustnet-wip/terraform/trustnet-services/main.tf`
- `~/GitProjects/TrustNet/trustnet-wip/terraform/cloudfront-rewrite.js`

**Google Play Documentation**:
- Privacy Policy requirements: https://play.google.com/about/privacy-security-deception/families/
- Compliance guidelines: https://play.google.com/about/developer-content-policy/

**Apple App Store Documentation**:
- Privacy requirements: https://developer.apple.com/app-store/privacy/
- App Store guidelines: https://developer.apple.com/app-store/review/guidelines/

---

**Document Status**: Draft Plan Ready for Implementation  
**Next Action**: Begin Phase 1 (Project Setup)
